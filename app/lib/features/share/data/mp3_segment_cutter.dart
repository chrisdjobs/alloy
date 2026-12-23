import 'dart:math' as math;
import 'dart:typed_data';

/// Cuts an approximate segment out of an MP3 without decoding or re-encoding.
///
/// The file is walked frame by frame: ID3v2 tags are skipped and each frame
/// header yields its length and duration, so the cut starts and ends on frame
/// boundaries at the requested times. A byte offset derived from the duration
/// cannot work because cover tags and variable bitrates move the audio far
/// from its proportional position.
final class Mp3SegmentCutter {
  /// Creates the cutter.
  const new();

  /// Bytes of the MP3 frames between [start] and [end].
  ///
  /// [total] is the tag duration of the track; the range is clamped to it.
  /// Returns null when there is no audio left in the range.
  Uint8List? cut(
    Uint8List bytes, {
    required Duration start,
    required Duration end,
    required Duration total,
  }) {
    if (bytes.isEmpty || total <= Duration.zero) return null;
    final totalUs = total.inMicroseconds;
    final startUs = start.inMicroseconds.clamp(0, totalUs);
    final endUs = end.inMicroseconds.clamp(0, totalUs);
    if (endUs <= startUs) return null;

    final first = _firstFrame(bytes, _audioStart(bytes));
    if (first == null) {
      // A stream the header parser cannot walk still gets the old approximate
      // cut instead of losing its audio altogether.
      return _proportionalCut(
        bytes,
        startUs: startUs,
        endUs: endUs,
        totalUs: totalUs,
      );
    }

    int? from;
    int? to;
    var offset = first;
    var timeUs = 0.0;
    while (offset + 4 <= bytes.length) {
      final header = _Header.parse(bytes, offset);
      if (header == null) break;
      final frameEnd = offset + header.length;
      if (frameEnd > bytes.length) break;
      if (!header.isMetadata) {
        final frameEndUs =
            timeUs +
            header.samples * Duration.microsecondsPerSecond / header.sampleRate;
        if (from == null && frameEndUs > startUs + _epsilonUs) from = offset;
        if (from != null && frameEndUs >= endUs - _epsilonUs) {
          to = frameEnd;
          break;
        }
        timeUs = frameEndUs;
      }
      offset = frameEnd;
    }
    if (from == null) return null;
    to ??= offset;
    if (to <= from) return null;
    return bytes.sublist(from, to);
  }

  /// First byte after the ID3v2 tag or tags that open the file.
  int _audioStart(Uint8List bytes) {
    var offset = 0;
    while (offset + 10 <= bytes.length &&
        bytes[offset] == 0x49 &&
        bytes[offset + 1] == 0x44 &&
        bytes[offset + 2] == 0x33) {
      final flags = bytes[offset + 5];
      final size =
          ((bytes[offset + 6] & 0x7F) << 21) |
          ((bytes[offset + 7] & 0x7F) << 14) |
          ((bytes[offset + 8] & 0x7F) << 7) |
          (bytes[offset + 9] & 0x7F);
      // A tag with a footer adds ten bytes after its declared size.
      final footer = (flags & 0x10) == 0 ? 0 : 10;
      offset += 10 + size + footer;
    }
    return offset.clamp(0, bytes.length);
  }

  /// Offset of the first MP3 frame at or after [from], or null when there is
  /// no valid frame left.
  ///
  /// A header is accepted when the frame after it also parses, so a run of
  /// bytes that only looks like a sync word inside artwork or padding is not
  /// taken for the start of the audio.
  int? _firstFrame(Uint8List bytes, int from) {
    for (var i = math.max(0, from); i + 4 <= bytes.length; i++) {
      final header = _Header.parse(bytes, i);
      if (header == null) continue;
      final next = i + header.length;
      if (next > bytes.length) continue;
      if (next == bytes.length ||
          bytes.length - next <= 128 ||
          _Header.parse(bytes, next) != null) {
        return i;
      }
    }
    return null;
  }

  /// Old byte-proportion cut, kept for MP3 streams the parser cannot read.
  Uint8List? _proportionalCut(
    Uint8List bytes, {
    required int startUs,
    required int endUs,
    required int totalUs,
  }) {
    final startByte = bytes.length * startUs ~/ totalUs;
    final endByte = (bytes.length * endUs / totalUs).ceil();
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

  /// Half a microsecond of tolerance when comparing frame times.
  static const double _epsilonUs = 0.5;
}

/// Parsed MPEG audio frame header.
final class _Header {
  const new({
    required this.length,
    required this.samples,
    required this.sampleRate,
    required this.isMetadata,
  });

  /// Frame length in bytes, header included.
  final int length;

  /// PCM samples the frame decodes to.
  final int samples;

  /// Sample rate of the frame in Hz.
  final int sampleRate;

  /// Whether the frame only carries a Xing, Info or VBRI header and no audio.
  final bool isMetadata;

  /// Header and frame facts at [offset], or null when no valid header is there.
  static _Header? parse(Uint8List bytes, int offset) {
    if (offset < 0 || offset + 4 > bytes.length) return null;
    if (bytes[offset] != 0xFF || (bytes[offset + 1] & 0xE0) != 0xE0) {
      return null;
    }
    final b1 = bytes[offset + 1];
    final version = (b1 >> 3) & 0x03;
    final layerBits = (b1 >> 1) & 0x03;
    if (version == 1 || layerBits == 0) return null;
    final hasCrc = (b1 & 0x01) == 0;
    final b2 = bytes[offset + 2];
    final bitrateIndex = (b2 >> 4) & 0x0F;
    final rateIndex = (b2 >> 2) & 0x03;
    if (bitrateIndex == 0 || bitrateIndex == 15 || rateIndex == 3) {
      return null;
    }
    final padding = (b2 >> 1) & 0x01;
    final mpeg1 = version == 3;
    final layer = 4 - layerBits;
    final bitrateKbps = (mpeg1
        ? _bitratesV1
        : _bitratesV2)[layer - 1][bitrateIndex];
    final sampleRate = _sampleRates[version][rateIndex];
    if (bitrateKbps == 0 || sampleRate == 0) return null;
    final bitrate = bitrateKbps * 1000;
    final int length;
    if (layer == 1) {
      length = ((12 * bitrate) ~/ sampleRate + padding) * 4;
    } else if (layer == 3 && !mpeg1) {
      length = (72 * bitrate) ~/ sampleRate + padding;
    } else {
      length = (144 * bitrate) ~/ sampleRate + padding;
    }
    if (length < 4) return null;
    final samples = layer == 1 ? 384 : (layer == 2 || mpeg1 ? 1152 : 576);
    final mono = ((bytes[offset + 3] >> 6) & 0x03) == 3;
    final sideInfo = mpeg1 ? (mono ? 17 : 32) : (mono ? 9 : 17);
    final payload = offset + 4 + (hasCrc ? 2 : 0);
    final metadata =
        layer == 3 &&
        (_isTagged(bytes, offset + 36, 'VBRI') ||
            _isTagged(bytes, payload + sideInfo, 'Xing') ||
            _isTagged(bytes, payload + sideInfo, 'Info'));
    return _Header(
      length: length,
      samples: samples,
      sampleRate: sampleRate,
      isMetadata: metadata,
    );
  }

  static bool _isTagged(Uint8List bytes, int offset, String tag) {
    if (offset < 0 || offset + tag.length > bytes.length) return false;
    for (var i = 0; i < tag.length; i++) {
      if (bytes[offset + i] != tag.codeUnitAt(i)) return false;
    }
    return true;
  }

  /// Bitrates in kbps by layer (I, II, III), MPEG 1.
  static const _bitratesV1 = <List<int>>[
    [0, 32, 64, 96, 128, 160, 192, 224, 256, 288, 320, 352, 384, 416, 448, 0],
    [0, 32, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 384, 0],
    [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0],
  ];

  /// Bitrates in kbps by layer (I, II, III), MPEG 2 and 2.5.
  static const _bitratesV2 = <List<int>>[
    [0, 32, 48, 56, 64, 80, 96, 112, 128, 144, 160, 176, 192, 224, 256, 0],
    [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0],
    [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0],
  ];

  /// Sample rates in Hz by version (2.5, reserved, 2, 1).
  static const _sampleRates = <List<int>>[
    [11025, 12000, 8000],
    [0, 0, 0],
    [22050, 24000, 16000],
    [44100, 48000, 32000],
  ];
}
