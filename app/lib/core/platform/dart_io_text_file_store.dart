import 'dart:io';

import 'package:alloy/core/platform/text_file_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [TextFileStore] under the app support directory.
///
/// The support directory survives launches and lives with the app's private
/// data, so small state files do not collide with user documents.
final class DartIoTextFileStore implements TextFileStore {
  /// Creates the store; [directory] defaults to the app support folder.
  new({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directory;

  @override
  Future<String?> read(String relativePath) async {
    final file = await _file(relativePath);
    if (!file.existsSync()) return null;
    return await file.readAsString();
  }

  @override
  Future<void> write(String relativePath, String contents) async {
    final file = await _file(relativePath);
    await file.writeAsString(contents, flush: true);
  }

  Future<File> _file(String relativePath) async {
    final base = await _directory();
    final file = File(p.join(base.path, relativePath));
    await file.parent.create(recursive: true);
    return file;
  }
}
