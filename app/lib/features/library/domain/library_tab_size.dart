/// Size of the library tab labels.
enum LibraryTabSize {
  /// Default size.
  large,

  /// One step smaller.
  medium,

  /// Compact labels.
  small;

  /// Font size of the tab labels in logical pixels.
  double get fontSize => switch (this) {
    LibraryTabSize.large => 14,
    LibraryTabSize.medium => 12,
    LibraryTabSize.small => 11,
  };
}
