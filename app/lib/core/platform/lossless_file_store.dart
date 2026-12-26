/// File operations the downloader needs from the host.
///
/// Lives in `core/platform` so the downloader keeps `dart:io` out of its code
/// and tests can point it at a temporary folder.
abstract interface class LosslessFileStore {
  /// Temporary folder where downloads are staged and tagged before publishing.
  Future<String> stagingDirectory();

  /// Publishes the finished file at [sourcePath] as [fileName] with [mimeType]
  /// inside the `Alloy` folder and returns where it landed.
  ///
  /// [downloadFolder] is the folder chosen in settings, as a directory path or
  /// a storage access framework URI; null keeps the default public downloads
  /// location. [subDirectory] is an optional nested folder inside `Alloy`,
  /// such as an album folder.
  Future<String> publish({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    String? downloadFolder,
    String? subDirectory,
  });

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
