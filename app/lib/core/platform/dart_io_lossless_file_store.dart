import 'dart:io';

import 'package:alloy/core/platform/download_folder_store.dart';
import 'package:alloy/core/platform/lossless_file_store.dart';
import 'package:alloy/core/platform/public_file_user_file_saver.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:public_file_saver/public_file_saver.dart';

/// [LosslessFileStore] backed by `dart:io`, `path_provider` and
/// `public_file_saver`.
///
/// Downloads are staged in the app's temporary folder so tagging works on a
/// real path, then published into the `Alloy` folder the listener picked in
/// settings, or the default public Downloads folder (`Downloads/Alloy` on
/// Android 10+ through MediaStore, the user's Downloads folder elsewhere), the
/// same place shared videos land. That keeps finished music visible to file
/// managers and other apps instead of hiding it inside app data.
final class DartIoLosslessFileStore implements LosslessFileStore {
  /// Creates the store.
  ///
  /// [publicDirectory] replaces the default public folder; tests point it at a
  /// temporary directory so they never write into the real Downloads folder.
  /// [downloadFolders] writes into a picked storage access framework folder.
  const new({
    this.publicDirectory,
    this.downloadFolders = const UnsupportedDownloadFolderStore(),
  });

  /// Replaces the default public folder; tests point it at a temporary folder.
  final String? publicDirectory;

  /// Writes into a folder chosen through the storage access framework.
  final DownloadFolderStore downloadFolders;

  @override
  Future<String> stagingDirectory() async {
    final temp = await getTemporaryDirectory();
    return p.join(temp.path, 'downloads');
  }

  @override
  Future<String> publish({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    String? downloadFolder,
    String? subDirectory,
  }) async {
    final source = File(sourcePath);
    final chosen = downloadFolder?.trim();
    final nested = _nestedPath(subDirectory);
    final alloyPath = [PublicFileUserFileSaver.folder, ...nested];
    if (chosen != null && chosen.isNotEmpty) {
      if (chosen.startsWith('content://')) {
        return await downloadFolders.saveBytes(
          folder: chosen,
          fileName: p.posix.joinAll([...alloyPath, fileName]),
          bytes: await source.readAsBytes(),
        );
      }
      return await _moveInto(
        source,
        p.joinAll([chosen, ...alloyPath]),
        fileName,
      );
    }
    final override = publicDirectory;
    if (override != null) {
      return await _moveInto(
        source,
        p.joinAll([override, ...nested]),
        fileName,
      );
    }
    final subDir = p.posix.joinAll(alloyPath);
    final saved = await PublicFileSaver().save(
      bytes: await source.readAsBytes(),
      fileName: fileName,
      mimeType: mimeType,
      subDir: subDir,
    );
    if (saved == null || !saved.isSuccess) {
      throw Exception(
        'Could not save $fileName to the public Downloads folder',
      );
    }
    return saved.path ?? p.posix.join('Download', subDir, saved.fileName);
  }

  /// Segments of [subDirectory], which may use `/` or host separators.
  List<String> _nestedPath(String? subDirectory) {
    return (subDirectory ?? '')
        .split(RegExp(r'[\\/]'))
        .map((segment) => segment.trim())
        .where((segment) => segment.isNotEmpty)
        .toList();
  }

  Future<String> _moveInto(
    File source,
    String folderPath,
    String fileName,
  ) async {
    final folder = Directory(folderPath);
    await folder.create(recursive: true);
    final target = File(p.join(folder.path, fileName));
    if (p.equals(source.path, target.path)) return target.path;
    try {
      await source.rename(target.path);
    } on FileSystemException {
      if (target.existsSync()) await target.delete();
      await source.rename(target.path);
    }
    return target.path;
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
