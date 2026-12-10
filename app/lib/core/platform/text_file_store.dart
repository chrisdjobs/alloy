/// Reads and writes a small text file in the app's private support folder.
abstract interface class TextFileStore {
  /// Reads [relativePath], or returns null when the file does not exist.
  Future<String?> read(String relativePath);

  /// Replaces [relativePath] with [contents], creating its folders.
  Future<void> write(String relativePath, String contents);
}
