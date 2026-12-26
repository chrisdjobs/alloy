import 'dart:io';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/download_folder_store.dart';
import 'package:alloy/core/platform/folder_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [DownloadFolderStore] backed by `dart:io` and the host folder picker.
///
/// Used on desktop hosts, where the picked folder is a plain directory path
/// the app can write to without a storage permission.
final class DartIoDownloadFolderStore implements DownloadFolderStore {
  /// Creates the store.
  const new();

  static const _fileName = 'download_folder.txt';

  @override
  Future<String?> pickFolder() => const FilePickerFolderPicker().pickFolder();

  @override
  Future<String> saveBytes({
    required String folder,
    required String fileName,
    required List<int> bytes,
  }) async {
    final target = File(p.join(folder, fileName));
    await target.parent.create(recursive: true);
    await target.writeAsBytes(bytes, flush: true);
    return target.path;
  }

  @override
  Future<String?> loadPersistedFolder() async {
    try {
      final file = await _file();
      if (!file.existsSync()) return null;
      final folder = (await file.readAsString()).trim();
      return folder.isEmpty ? null : folder;
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not read the downloads folder',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<void> persistFolder(String folder) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(folder, flush: true);
    } on Exception catch (error, stackTrace) {
      // The settings still hold the folder; only the host copy is lost.
      Logger.error(
        'Could not store the downloads folder',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<File> _file() async {
    final directory = await getApplicationSupportDirectory();
    return File(p.join(directory.path, _fileName));
  }
}
