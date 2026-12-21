import 'dart:io';

import 'package:alloy/core/platform/lossless_file_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [LosslessFileStore] backed by `dart:io` and `path_provider`.
///
/// Android gets the app-specific external Downloads folder, where no runtime
/// permission is needed; Linux and macOS get the user's Downloads folder. A
/// platform without one falls back to its documents folder.
final class DartIoLosslessFileStore implements LosslessFileStore {
  /// Creates the store.
  const new();

  @override
  Future<String> defaultOutputDirectory() async {
    final base = await _baseDirectory();
    return p.join(base.path, 'Alloy');
  }

  Future<Directory> _baseDirectory() async {
    try {
      final downloads = await getDownloadsDirectory();
      if (downloads != null) return downloads;
      // path_provider reports a platform without downloads this way.
      // ignore: avoid_catching_errors
    } on UnsupportedError {
      // The platform has no downloads concept; app storage is next.
    }
    return await getApplicationDocumentsDirectory();
  }

  @override
  Future<void> ensureDirectory(String directory) async {
    await Directory(directory).create(recursive: true);
  }

  @override
  Future<List<int>?> readHead(String path, {int maxBytes = 64}) async {
    RandomAccessFile? file;
    try {
      file = await File(path).open();
      return await file.read(maxBytes);
    } on FileSystemException {
      return null;
    } finally {
      await file?.close();
    }
  }

  @override
  Future<void> replace({required String from, required String to}) async {
    final target = File(to);
    try {
      await File(from).rename(to);
    } on FileSystemException {
      // Windows refuses to rename over an existing file; elsewhere this
      // branch never runs because rename replaces atomically.
      if (target.existsSync()) await target.delete();
      await File(from).rename(to);
    }
  }

  @override
  Future<void> delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone; the caller only wants it removed.
    }
  }

  @override
  Future<int?> sizeOf(String path) async {
    try {
      final file = File(path);
      if (!file.existsSync()) return null;
      return await file.length();
    } on FileSystemException {
      return null;
    }
  }
}
