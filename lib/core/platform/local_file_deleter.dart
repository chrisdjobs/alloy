import 'dart:io';

/// Removes the files behind local tracks.
///
/// Separate from `LocalAudioFiles` so the platform can answer the whole batch
/// at once: Android shows a single system confirmation for every copy.
abstract interface class LocalFileDeleter {
  /// Deletes the files at [paths] and returns the ones still on disk.
  ///
  /// Files that are already gone count as deleted. Throws when the platform
  /// cannot run the deletion at all; a refused deletion only leaves paths in
  /// the result.
  Future<List<String>> deleteFiles(Iterable<String> paths);
}

/// [LocalFileDeleter] backed by `dart:io`.
final class DartIoFileDeleter implements LocalFileDeleter {
  /// Creates the file system deleter.
  const new();

  @override
  Future<List<String>> deleteFiles(Iterable<String> paths) async {
    final remaining = <String>[];
    for (final path in paths) {
      try {
        await File(path).delete();
      } on PathNotFoundException {
        // Already gone, so there is nothing left to remove.
      } on FileSystemException {
        remaining.add(path);
      }
    }
    return remaining;
  }
}
