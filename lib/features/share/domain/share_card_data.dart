import 'dart:typed_data';

import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/share/domain/share_card_labels.dart';
import 'package:alloy/features/share/domain/share_config.dart';

/// Everything a share card needs to be drawn.
final class ShareCardData {
  /// Creates the card data.
  const new({
    required this.track,
    required this.config,
    this.labels = const ShareCardLabels(),
    this.lines = const <LyricLine>[],
    this.activeLine,
    this.coverBytes,
    this.backdropBytes,
    this.backdropColorArgb,
  });

  /// Track the card is about.
  final Track track;

  /// Listener choices that shape the card.
  final ShareConfig config;

  /// Localized text drawn on the card.
  final ShareCardLabels labels;

  /// Lyric lines drawn on the card, in order.
  final List<LyricLine> lines;

  /// Index in [lines] of the line the editor marks as playing, or null.
  ///
  /// Only the editor marks it; the exported card leaves it null.
  final int? activeLine;

  /// Encoded cover image, when the track has one.
  final Uint8List? coverBytes;

  /// Tiny pre-blurred cover used by the cover background style.
  final Uint8List? backdropBytes;

  /// Dominant color of the cover, used by the derived gradients.
  final int? backdropColorArgb;
}
