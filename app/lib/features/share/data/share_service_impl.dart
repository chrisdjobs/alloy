import 'dart:typed_data';

import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/local_file_reader.dart';
import 'package:alloy/core/platform/native_audio_channel.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/share/data/audio_segment_cutter.dart';
import 'package:alloy/features/share/domain/share_audio_format.dart';
import 'package:alloy/features/share/domain/share_card.dart';
import 'package:alloy/features/share/domain/share_card_data.dart';
import 'package:alloy/features/share/domain/share_card_labels.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';
import 'package:alloy/features/share/domain/share_card_renderer.dart';
import 'package:alloy/features/share/domain/share_config.dart';
import 'package:alloy/features/share/domain/share_file_saver.dart';
import 'package:alloy/features/share/domain/share_gateway.dart';
import 'package:alloy/features/share/domain/share_service.dart';
import 'package:alloy/features/share/domain/share_video_renderer.dart';

/// [ShareService] that renders the card, cuts the audio and uses the platform.
final class ShareServiceImpl implements ShareService {
  /// Creates the service with its platform pieces.
  const new({
    required this.renderer,
    required this.videoRenderer,
    required this.artwork,
    required this.resolveUri,
    required this.files,
    required this.audioChannel,
    required this.gateway,
    required this.saver,
  });

  /// Draws the card.
  final ShareCardRenderer renderer;

  /// Encodes the card and its audio into one MP4, when the platform can.
  final ShareVideoRenderer videoRenderer;

  /// Source of the cover and its dominant color.
  final ArtworkRepository artwork;

  /// Resolves the URI a track opens, used to read its audio file.
  final TrackUriResolver resolveUri;

  /// Reads the bytes of the local audio file.
  final LocalFileReader files;

  /// Decodes tracks that need re-encoding and encodes their M4A segment.
  final NativeAudioChannel audioChannel;

  /// Opens the platform share sheet.
  final ShareGateway gateway;

  /// Writes the files where the listener can find them.
  final ShareFileSaver saver;

  @override
  bool get canShare => gateway.supported;

  @override
  Future<bool> canExtractAudio(Track track) async {
    if (track.duration == null || track.duration! <= Duration.zero) {
      return false;
    }
    final uri = resolveUri(track);
    return uri.isScheme('file') && _sourceHint(track, uri.toFilePath()) != null;
  }

  @override
  Future<Result<ShareCardPreview>> renderCard({
    required Track track,
    required ShareConfig config,
    required int width,
    ShareCardLabels labels = const ShareCardLabels(),
    List<LyricLine> lines = const <LyricLine>[],
  }) async {
    try {
      final data = await _data(
        track: track,
        config: config,
        labels: labels,
        lines: lines,
      );
      final height = (width / config.format.aspectRatio).round();
      return Ok(
        await renderer.renderPreview(data, width: width, height: height),
      );
    } on Object catch (error, stackTrace) {
      return Err(
        Failure.unknown(
          message: 'Could not draw the share card',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<ShareArtifacts>> prepare({
    required Track track,
    required ShareConfig config,
    ShareCardLabels labels = const ShareCardLabels(),
    List<LyricLine> lines = const <LyricLine>[],
    int? activeLine,
  }) async {
    try {
      final audio = config.withAudio ? await _cutAudio(track, config) : null;
      final effective = config.copyWith(withAudio: audio != null);
      final name = _baseName(track);
      final width = config.format.exportWidth;
      final height = config.format.exportHeight;
      if (config.withAudio && audio == null) {
        // The listener asked for audio and the track could not provide it;
        // the screen reports it instead of encoding a video that would lose
        // the segment.
        final image = await _render(
          track: track,
          config: effective,
          labels: labels,
          lines: lines,
          activeLine: activeLine,
          width: width,
        );
        return Ok(ShareArtifacts(imageBytes: image, imageName: '$name.png'));
      }
      if (videoRenderer.supported) {
        try {
          final data = await _data(
            track: track,
            config: effective,
            labels: labels,
            lines: lines,
          );
          final video = await videoRenderer.renderMp4(
            frame: _frameBuilder(data: data, width: width, height: height),
            width: width,
            height: height,
            duration: config.length,
            audioBytes: audio?.bytes,
            audioFormat: audio?.format,
          );
          return Ok(
            ShareArtifacts(
              videoBytes: video,
              videoName: '$name.mp4',
              videoHasAudio: audio != null,
            ),
          );
        } on Object catch (error) {
          // A device without a usable encoder still gets the image and the
          // audio segment instead of losing the share. The encoder can throw
          // errors as well as exceptions; both must fall back.
          Logger.warning('Could not encode the share video: $error');
        }
      }
      final image = await _render(
        track: track,
        config: effective,
        labels: labels,
        lines: lines,
        activeLine: activeLine,
        width: width,
      );
      return Ok(
        ShareArtifacts(
          imageBytes: image,
          imageName: '$name.png',
          audioBytes: audio?.bytes,
          audioName: audio == null ? null : '$name.${audio.format.extension}',
          audioFormat: audio?.format,
        ),
      );
    } on Object catch (error, stackTrace) {
      return Err(
        Failure.unknown(
          message: 'Could not prepare the share',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> share(ShareArtifacts artifacts, {String? text}) {
    if (artifacts.hasVideo) {
      return gateway.shareFiles([
        ShareFile(
          name: artifacts.videoName!,
          bytes: artifacts.videoBytes!,
          mimeType: 'video/mp4',
        ),
      ], text: text);
    }
    return gateway.shareFiles([
      if (artifacts.hasImage)
        ShareFile(
          name: artifacts.imageName!,
          bytes: artifacts.imageBytes!,
          mimeType: 'image/png',
        ),
      if (artifacts.hasAudio)
        ShareFile(
          name: artifacts.audioName!,
          bytes: artifacts.audioBytes!,
          mimeType:
              artifacts.audioFormat?.mimeType ?? ShareAudioFormat.mp3.mimeType,
        ),
    ], text: text);
  }

  @override
  Future<Result<ShareSavedFiles>> save(ShareArtifacts artifacts) {
    return saver.save(artifacts);
  }

  Future<ShareCardData> _data({
    required Track track,
    required ShareConfig config,
    required ShareCardLabels labels,
    required List<LyricLine> lines,
    int? activeLine,
  }) async {
    final visual = track.artworkRef == null
        ? null
        : await artwork.visualFor(track.artworkRef!, ArtworkSize.large);
    return ShareCardData(
      track: track,
      config: config,
      labels: labels,
      lines: lines,
      activeLine: activeLine,
      coverBytes: visual?.cover,
      backdropBytes: visual?.backdrop,
      backdropColorArgb: visual?.backdropColorArgb,
    );
  }

  Future<Uint8List> _render({
    required Track track,
    required ShareConfig config,
    required ShareCardLabels labels,
    required List<LyricLine> lines,
    required int width,
    int? activeLine,
  }) async {
    final data = await _data(
      track: track,
      config: config,
      labels: labels,
      lines: lines,
      activeLine: activeLine,
    );
    final height = (width / config.format.aspectRatio).round();
    return await renderer.renderPng(data, width: width, height: height);
  }

  /// Builds the RGBA frames of the video, one per time the encoder asks for.
  ///
  /// Only the lyrics card moves. Each frame paints the line that is sounding
  /// at that moment, but the card is rasterized again only when that line
  /// changes: a 30 s clip pays one rasterization per line, not one per frame.
  /// `dart:ui` works only on the root isolate, so the work stays here and
  /// yields between renders to keep the spinner of the screen alive.
  Future<Uint8List> Function(Duration time) _frameBuilder({
    required ShareCardData data,
    required int width,
    required int height,
  }) {
    final animate =
        data.config.card == ShareCard.lyrics && data.lines.isNotEmpty;
    Uint8List? frame;
    int? line;
    return (time) async {
      if (!animate) {
        frame ??= await renderer.renderRgba(data, width: width, height: height);
        return frame!;
      }
      final active = _activeLineAt(data.lines, data.config.start + time);
      if (active != line || frame == null) {
        frame = await renderer.renderRgba(
          _withActiveLine(data, active),
          width: width,
          height: height,
        );
        line = active;
        await Future<void>.delayed(Duration.zero);
      }
      return frame!;
    };
  }

  /// Index in [lines] of the line sounding at [time], or null before the
  /// first one starts.
  int? _activeLineAt(List<LyricLine> lines, Duration time) {
    int? active;
    for (var index = 0; index < lines.length; index++) {
      if (lines[index].start > time) break;
      active = index;
    }
    return active;
  }

  ShareCardData _withActiveLine(ShareCardData data, int? activeLine) {
    return ShareCardData(
      track: data.track,
      config: data.config,
      labels: data.labels,
      lines: data.lines,
      activeLine: activeLine,
      coverBytes: data.coverBytes,
      backdropBytes: data.backdropBytes,
      backdropColorArgb: data.backdropColorArgb,
    );
  }

  Future<ShareAudioSegment?> _cutAudio(Track track, ShareConfig config) async {
    final total = track.duration;
    if (total == null || total <= Duration.zero) return null;
    final uri = resolveUri(track);
    if (!uri.isScheme('file')) return null;
    final path = uri.toFilePath();
    final hint = _sourceHint(track, path);
    if (hint == null) return null;
    final bytes = await files.readBytes(path);
    if (bytes == null) {
      Logger.warning('Could not read the audio of ${track.id}');
      return null;
    }
    return await AudioSegmentCutter(channel: audioChannel).cut(
      bytes: bytes,
      sourceHint: hint,
      start: config.start,
      end: config.end,
      total: total,
    );
  }

  /// Format hint of the local file, without the dot, or null when the share
  /// cannot decode it.
  ///
  /// The extension of the path wins because the host decoder writes a temp
  /// file with it; the track format covers files without an extension.
  String? _sourceHint(Track track, String path) {
    final extension = _extension(path);
    if (_shareableFormats.contains(extension)) return extension;
    final format = track.format?.toLowerCase().trim();
    if (format != null && _shareableFormats.contains(format)) return format;
    return null;
  }

  static const _shareableFormats = {'mp3', 'flac', 'ogg', 'opus', 'm4a'};

  String _extension(String path) {
    final slash = path.lastIndexOf('/');
    final dot = path.lastIndexOf('.');
    if (dot <= slash || dot == path.length - 1) return '';
    return path.substring(dot + 1).toLowerCase();
  }

  String _baseName(Track track) {
    final raw = [track.title, track.artist].whereType<String>().join(' - ');
    final slug = raw
        .replaceAll(RegExp('[^A-Za-z0-9 _-]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final safe = slug.isEmpty ? 'alloy-share' : slug;
    final limited = safe.length > 60 ? safe.substring(0, 60).trim() : safe;
    return 'alloy-$limited';
  }
}
