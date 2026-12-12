import 'dart:typed_data';

/// Writes short-lived files the system may clean at any time.
abstract interface class TempFileWriter {
  /// Writes [bytes] as [name] into the temporary area and returns its path.
  Future<String> write({required String name, required Uint8List bytes});

  /// Reserves [name] in the temporary area and returns its path.
  ///
  /// The file is created empty so a native writer can open it; its contents
  /// only matter after the caller writes them.
  Future<String> reserve({required String name});

  /// Reads [path] and deletes it afterwards.
  ///
  /// Returns null when the file is not there or cannot be read.
  Future<Uint8List?> readAndDelete(String path);

  /// Deletes [path] when it is still there.
  Future<void> delete(String path);
}
