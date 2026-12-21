/// File operations the lossless downloader needs from the host.
///
/// Lives in `core/platform` so the downloader keeps `dart:io` out of its code
/// and tests can point it at a temporary folder.
abstract interface class LosslessFileStore {
  /// Folder where finished downloads land by default on this platform.
  Future<String> defaultOutputDirectory();

  /// Creates [directory] when it does not exist.
  Future<void> ensureDirectory(String directory);

  /// Reads up to [maxBytes] from the start of [path]; null when unreadable.
  Future<List<int>?> readHead(String path, {int maxBytes = 64});

  /// Moves [from] over [to], replacing [to] when it already exists.
  Future<void> replace({required String from, required String to});

  /// Deletes [path] when it exists.
  Future<void> delete(String path);

  /// Size of the file at [path] in bytes; null when it does not exist.
  Future<int?> sizeOf(String path);
}
