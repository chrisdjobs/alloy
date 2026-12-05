/// Geometry of the scrolling window that shows lyrics on the lyrics card.
///
/// The card and the on-screen preview share these fractions, so the window
/// slides on screen exactly where the exported still places it. Every value is
/// relative: [top] and [bottom] to the card height, [anchor] and the fade to
/// the viewport, and a row to the viewport through [rows].
abstract final class ShareLyricsWindow {
  /// Fraction of the card height where the lyrics window starts.
  static double top({required bool story}) => story ? 0.15 : 0.13;

  /// Fraction of the card height where the lyrics window ends.
  ///
  /// The small footer sits below it, above the audio chip.
  static double bottom({required bool story}) => story ? 0.775 : 0.735;

  /// Single-line lyric rows that fit in the window.
  ///
  /// A 30 s segment usually carries more lines than this, so the window
  /// scrolls while the clip plays instead of shrinking the type to fit them.
  /// A line that does not fit in the width wraps and takes more than one row.
  static const int rows = 7;

  /// Font size as a fraction of one row.
  ///
  /// Close to the Now Playing lyrics relative to the card, so the lines read
  /// as lyrics and not as a headline.
  static const double fontShare = 0.36;

  /// Separation between two lyric entries, as a fraction of one row.
  static const double gapShare = 0.45;

  /// Where the active row starts inside the window, as a fraction.
  ///
  /// Matches the Now Playing lyrics, which keep the current line at 42% of
  /// the viewport instead of pushing it to an edge.
  static const double anchor = 0.42;

  /// Height of the fade at each open edge, as a fraction of the window.
  static const double fade = 0.14;
}
