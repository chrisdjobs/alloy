import 'package:alloy/features/share/domain/share_card.dart';
import 'package:alloy/features/share/domain/share_format.dart';
import 'package:alloy/features/share/domain/share_style.dart';

/// Everything the listener picks before sharing a track.
final class ShareConfig {
  /// Creates a configuration with the feed defaults.
  const new({
    this.card = ShareCard.cover,
    this.format = ShareFormat.square,
    this.style = ShareStyle.vivid,
    this.withAudio = true,
    this.start = Duration.zero,
    this.end = const Duration(seconds: 30),
    this.segmentCap = const Duration(seconds: 30),
    this.firstLine = -1,
    this.lastLine = -1,
  });

  /// Chosen card template.
  final ShareCard card;

  /// Chosen card shape.
  final ShareFormat format;

  /// Chosen background treatment.
  final ShareStyle style;

  /// Whether the audio segment travels with the image.
  final bool withAudio;

  /// Start of the shared audio segment.
  final Duration start;

  /// End of the shared audio segment.
  final Duration end;

  /// Longest segment the duration chips allow.
  final Duration segmentCap;

  /// First chosen lyric line, or -1 when the card uses the lines in the
  /// segment.
  final int firstLine;

  /// Last chosen lyric line, or -1 when the card uses the lines in the
  /// segment.
  final int lastLine;

  /// Length of the chosen audio segment.
  Duration get length => end - start;

  /// Whether the listener chose an explicit range of lyric lines.
  bool get hasLineRange => firstLine >= 0 && lastLine >= firstLine;

  /// Number of lyric lines in the chosen range, zero without a range.
  int get lineCount => hasLineRange ? lastLine - firstLine + 1 : 0;

  /// Returns a copy with the given values replaced.
  ShareConfig copyWith({
    ShareCard? card,
    ShareFormat? format,
    ShareStyle? style,
    bool? withAudio,
    Duration? start,
    Duration? end,
    Duration? segmentCap,
    int? firstLine,
    int? lastLine,
    bool clearLineRange = false,
  }) {
    return ShareConfig(
      card: card ?? this.card,
      format: format ?? this.format,
      style: style ?? this.style,
      withAudio: withAudio ?? this.withAudio,
      start: start ?? this.start,
      end: end ?? this.end,
      segmentCap: segmentCap ?? this.segmentCap,
      firstLine: clearLineRange ? -1 : (firstLine ?? this.firstLine),
      lastLine: clearLineRange ? -1 : (lastLine ?? this.lastLine),
    );
  }
}
