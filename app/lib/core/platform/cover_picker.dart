import 'dart:typed_data';

/// Lets the listener pick an image to use as a track cover.
abstract interface class CoverPicker {
  /// Returns the picked image bytes, or null when the user cancels.
  Future<Uint8List?> pickCover();
}

/// [CoverPicker] that never returns an image; used without a host.
final class NoCoverPicker implements CoverPicker {
  /// Creates the picker.
  const new();

  @override
  Future<Uint8List?> pickCover() async => null;
}
