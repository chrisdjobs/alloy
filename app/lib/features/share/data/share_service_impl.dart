import 'dart:typed_data';

import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/local_file_reader.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/share/data/mp3_segment_cutter.dart';
import 'package:alloy/features/share/domain/share_card_data.dart';
import 'package:alloy/features/share/domain/share_card_labels.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';
import 'package:alloy/features/share/domain/share_card_renderer.dart';
import 'package:alloy/features/share/domain/share_config.dart';
import 'package:alloy/features/share/domain/share_file_saver.dart';
import 'package:alloy/features/share/domain/share_gateway.dart';
import 'package:alloy/features/share/domain/share_service.dart';

/// [ShareService] that renders the card, cuts the audio and uses the platform.
final class ShareServiceImpl implements ShareService {
  /// Creates the service with its platform pieces.
  const new({
    required this.renderer,
    required this.artwork,
    required this.resolveUri,
    required this.files,
    required this.gateway,
    required this.saver,
  });

  /// Draws the card.
  final ShareCardRenderer renderer;

  /// Source of the cover and its dominant color.
  final ArtworkRepository artwork;

  /// Resolves the URI a track opens, used to read its audio file.
  final TrackUriResolver resolveUri;

  /// Reads the bytes of the local audio file.
  final LocalFileReader files;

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
    return uri.isScheme('file') && _isMp3(track, uri.toFilePath());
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
    } on Exception catch (error, stackTrace) {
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
      final image = await _render(
        track: track,
        config: config.copyWith(withAudio: audio != null),
        labels: labels,
        lines: lines,
        activeLine: activeLine,
        width: config.format.exportWidth,
      );
      final name = _baseName(track);
      return Ok(
        ShareArtifacts(
          imageBytes: image,
          imageName: '$name.png',
          audioBytes: audio,
          audioName: audio == null ? null : '$name.mp3',
        ),
      );
    } on Exception catch (error, stackTrace) {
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
    return gateway.shareFiles([
      ShareFile(
        name: artifacts.imageName,
        bytes: artifacts.imageBytes,
        mimeType: 'image/png',
      ),
      if (artifacts.hasAudio)
        ShareFile(
          name: artifacts.audioName!,
          bytes: artifacts.audioBytes!,
          mimeType: 'audio/mpeg',
        ),
    ], text: text);
  }

  @override
  Future<Result<void>> shareAudio(ShareArtifacts artifacts, {String? text}) {
    if (!artifacts.hasAudio) {
      return Future.value(
        const Err(Failure.notFound(message: 'The share has no audio segment')),
      );
    }
    return gateway.shareFiles([
      ShareFile(
        name: artifacts.audioName!,
        bytes: artifacts.audioBytes!,
        mimeType: 'audio/mpeg',
      ),
    ], text: text);
  }

  @override
  Future<Result<ShareSavedFiles>> save(ShareArtifacts artifacts) {
    return saver.save(
      imageName: artifacts.imageName,
      imageBytes: artifacts.imageBytes,
      audioName: artifacts.hasAudio ? artifacts.audioName : null,
      audioBytes: artifacts.hasAudio ? artifacts.audioBytes : null,
    );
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

  Future<Uint8List?> _cutAudio(Track track, ShareConfig config) async {
    final total = track.duration;
    if (total == null || total <= Duration.zero) return null;
    final uri = resolveUri(track);
    if (!uri.isScheme('file')) return null;
    final path = uri.toFilePath();
    if (!_isMp3(track, path)) return null;
    final bytes = await files.readBytes(path);
    if (bytes == null) {
      Logger.warning('Could not read the audio of ${track.id}');
      return null;
    }
    return const Mp3SegmentCutter().cut(
      bytes,
      start: config.start,
      end: config.end,
      total: total,
    );
  }

  bool _isMp3(Track track, String path) {
    final format = track.format?.toLowerCase();
    return (format?.contains('mp3') ?? false) ||
        path.toLowerCase().endsWith('.mp3');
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
