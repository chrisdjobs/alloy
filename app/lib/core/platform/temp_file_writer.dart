import 'dart:typed_data';

/// Writes short-lived files the system may clean at any time.
abstract interface class TempFileWriter {
  /// Writes [bytes] as [name] into the temporary area and returns its path.
  Future<String> write({required String name, required Uint8List bytes});
}
