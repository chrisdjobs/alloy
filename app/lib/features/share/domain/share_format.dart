/// Shape of the exported share card.
enum ShareFormat {
  /// Vertical 9:16 card for stories and reels.
  story,

  /// Square 1:1 card for feeds.
  square;

  /// Width divided by height of the exported card.
  double get aspectRatio => switch (this) {
    ShareFormat.story => 9 / 16,
    ShareFormat.square => 1,
  };

  /// Width of the exported card; the height follows [aspectRatio].
  int get exportWidth => 1080;

  /// Height of the exported card.
  int get exportHeight => switch (this) {
    ShareFormat.story => 1920,
    ShareFormat.square => 1080,
  };
}
