import 'dart:typed_data';

/// Frame the editor draws for the share card.
///
/// The background is the exported card without lyrics and without the active
/// line, so it only changes when the configuration does. The screen draws the
/// lyric lines on top as live text, which lets the highlight and the scroll
/// follow the clip exactly like Now Playing. The exported still is drawn from
/// the same layout, with the line that is sounding at that moment.
final class ShareCardPreview {
  /// Creates the frame of one preview render.
  const new({required this.background, this.accentArgb});

  /// Encoded PNG of the card without lyric lines.
  final Uint8List background;

  /// Palette accent used for the active line, when the card has lyrics.
  ///
  /// The background does not carry the lyrics, so the live text needs the same
  /// color the exported card will use.
  final int? accentArgb;
}
