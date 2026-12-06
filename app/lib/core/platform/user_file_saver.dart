import 'dart:typed_data';

/// Writes an exported file into a folder the listener can reach later.
abstract interface class UserFileSaver {
  /// Saves [bytes] as [name] and returns the folder it landed in.
  ///
  /// Throws when the folder or the file cannot be written; callers decide how
  /// to report the failure.
  Future<String> save({required String name, required Uint8List bytes});
}
