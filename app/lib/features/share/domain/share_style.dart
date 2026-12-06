/// Background treatment of a share card.
enum ShareStyle {
  /// Vivid gradient derived from the cover.
  vivid,

  /// Desaturated gradient derived from the cover.
  muted,

  /// Near-black background.
  dark,

  /// The blurred cover itself, dimmed for text contrast.
  cover,

  /// Deep indigo gradient, independent of the cover.
  dusk,
}
