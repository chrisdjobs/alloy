import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/platform/temp_file_writer.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [TempFileWriter] writing into a `share` folder of the app cache.
///
/// The cache is temporary: the system may delete it whenever it needs space,
/// and uninstalling the app removes it, so sharing never fills the user's
/// storage.
final class DartIoTempFileWriter implements TempFileWriter {
  /// Creates the writer.
  const new();

  @override
  Future<String> write({required String name, required Uint8List bytes}) async {
    final file = File(await _path(name));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<String> reserve({required String name}) async {
    final file = File(await _path(name));
    await file.writeAsBytes(const <int>[], flush: true);
    return file.path;
  }

  @override
  Future<Uint8List?> readAndDelete(String path) async {
    final file = File(path);
    try {
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    } finally {
      await delete(path);
    }
  }

  @override
  Future<void> delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone; the cache is cleaned by the system anyway.
    }
  }

  Future<String> _path(String name) async {
    final base = await getTemporaryDirectory();
    final folder = Directory(p.join(base.path, 'share'));
    await folder.create(recursive: true);
    return p.join(folder.path, name);
  }
}
