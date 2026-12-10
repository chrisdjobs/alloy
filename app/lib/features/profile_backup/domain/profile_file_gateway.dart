import 'dart:typed_data';

/// Picks and saves the JSON file behind a profile.
abstract interface class ProfileFileGateway {
  /// Opens the file picker and returns the chosen bytes.
  ///
  /// Returns null when the listener cancels the picker.
  Future<Uint8List?> pickProfileFile();

  /// Saves [bytes] as [name] and returns where the file landed.
  ///
  /// Throws when the file cannot be written; the caller reports the failure.
  Future<String> saveProfileFile({
    required String name,
    required Uint8List bytes,
  });
}
