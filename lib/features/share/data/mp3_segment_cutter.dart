import 'dart:math' as math;
import 'dart:typed_data';

/// Cuts an approximate segment out of an MP3 without decoding or re-encoding.
final class Mp3SegmentCutter {
  /// Creates the cutter.
  const new();

  /// Bytes of the MP3 frames between [start] and [end].
  ///
  /// The byte offsets come from the duration proportion and then snap to the
  /// next frame header, so the segment starts on a frame and stays playable.
  /// It is approximate by design: there is no decoder to find exact
  /// timestamps, and the source file is never rewritten.
  Uint8List? cut(
    Uint8List bytes, {
    required Duration start,
    required Duration end,
    required Duration total,
  }) {
    if (bytes.isEmpty || total <= Duration.zero) return null;
    final totalMs = total.inMilliseconds;
    final startMs = start.inMilliseconds.clamp(0, totalMs);
    final endMs = end.inMilliseconds.clamp(0, totalMs);
    if (endMs <= startMs) return null;

    final startByte = bytes.length * startMs ~/ totalMs;
    final endByte = (bytes.length * endMs / totalMs).ceil();
    final from = _frameAtOrAfter(bytes, startByte) ?? math.max(0, startByte);
    final to = _frameAtOrAfter(bytes, endByte) ?? bytes.length;
    if (from >= bytes.length || to <= from) return null;
    return bytes.sublist(from, to);
  }

  /// First byte of an MP3 frame at or after [from], or null when there is none.
  int? _frameAtOrAfter(Uint8List bytes, int from) {
    for (var i = math.max(0, from); i + 1 < bytes.length; i++) {
      if (bytes[i] == 0xFF && (bytes[i + 1] & 0xE0) == 0xE0) return i;
    }
    return null;
  }
}
