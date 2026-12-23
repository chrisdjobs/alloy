import 'dart:typed_data';

import 'package:alloy/core/platform/native_audio_channel.dart';
import 'package:alloy/features/share/data/mp3_segment_cutter.dart';
import 'package:alloy/features/share/domain/share_audio_format.dart';

/// Audio segment ready to travel with a share.
final class ShareAudioSegment {
  /// Creates the segment with the container it was written in.
  const new({required this.bytes, required this.format});

  /// Encoded bytes of the segment.
  final Uint8List bytes;

  /// Container and MIME type of [bytes].
  final ShareAudioFormat format;
}

/// Cuts the audio segment of a share out of a local file.
///
/// MP3 sources are cut by frame headers without decoding. Other formats are
/// decoded to PCM by the host and re-encoded to AAC in M4A: Android has no
/// MP3 encoder, and the compressed frames of the other formats cannot be cut
/// by byte proportion.
final class AudioSegmentCutter {
  /// Creates the cutter with the host decoder and encoder.
  const new({required this.channel});

  /// Host that decodes the source and encodes the M4A segment.
  final NativeAudioChannel channel;

  /// Sample rate of the re-encoded segment; the share video also uses it.
  static const int sampleRate = 44100;

  /// Channels of the re-encoded segment.
  static const int channels = 2;

  /// Bitrate of the re-encoded segment.
  static const int bitrate = 192000;

  /// Segment of [bytes], an encoded file in [sourceHint] form, between [start]
  /// and [end] of a track of length [total].
  ///
  /// Returns null when the source cannot be read or the host cannot convert
  /// it.
  Future<ShareAudioSegment?> cut({
    required Uint8List bytes,
    required String sourceHint,
    required Duration start,
    required Duration end,
    required Duration total,
  }) async {
    if (bytes.isEmpty || total <= Duration.zero) return null;
    if (sourceHint == ShareAudioFormat.mp3.extension) {
      final cut = const Mp3SegmentCutter().cut(
        bytes,
        start: start,
        end: end,
        total: total,
      );
      if (cut == null || cut.isEmpty) return null;
      return ShareAudioSegment(bytes: cut, format: ShareAudioFormat.mp3);
    }
    final pcm = await channel.decodePcm(
      inputData: bytes,
      formatHint: sourceHint,
      sampleRate: sampleRate,
      channels: channels,
    );
    if (pcm == null || pcm.isEmpty) return null;
    final slice = _slice(pcm, start: start, end: end, total: total);
    if (slice.isEmpty) return null;
    final encoded = await channel.encodeM4a(
      pcm: slice,
      sampleRate: sampleRate,
      channels: channels,
      bitrate: bitrate,
    );
    if (encoded == null || encoded.isEmpty) return null;
    return ShareAudioSegment(bytes: encoded, format: ShareAudioFormat.m4a);
  }

  /// Stretch of [pcm] between [start] and [end], aligned to whole frames.
  ///
  /// The decoded stream starts at time zero and plays at [sampleRate], so the
  /// sample position comes straight from the requested time. Scaling by the
  /// decoded length over the tag duration would drift whenever the tag is
  /// not exact and misplace the lyrics against the sound.
  Uint8List _slice(
    Uint8List pcm, {
    required Duration start,
    required Duration end,
    required Duration total,
  }) {
    final totalUs = total.inMicroseconds;
    if (totalUs <= 0) return Uint8List(0);
    final startUs = start.inMicroseconds.clamp(0, totalUs);
    final endUs = end.inMicroseconds.clamp(0, totalUs);
    if (endUs <= startUs) return Uint8List(0);
    const frameBytes = channels * 2;
    final lastFrame = pcm.length - pcm.length % frameBytes;
    final from =
        (startUs * sampleRate ~/ Duration.microsecondsPerSecond) * frameBytes;
    var to =
        (endUs * sampleRate ~/ Duration.microsecondsPerSecond) * frameBytes;
    if (to > lastFrame) to = lastFrame;
    if (from >= to) return Uint8List(0);
    return Uint8List.sublistView(pcm, from, to);
  }
}
