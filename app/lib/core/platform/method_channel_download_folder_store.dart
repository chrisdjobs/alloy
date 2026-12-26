import 'package:alloy/core/platform/download_folder_store.dart';
import 'package:flutter/services.dart';

/// [DownloadFolderStore] backed by the `com.dynamjobs.alloy/download_folder`
/// channel.
///
/// Android gives the app a persisted content URI for the folder the listener
/// picks through the storage access framework; every write creates the missing
/// subfolders inside that tree and streams the bytes through `ContentResolver`.
final class MethodChannelDownloadFolderStore implements DownloadFolderStore {
  /// Creates the channel-backed store.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/download_folder');

  @override
  Future<String?> pickFolder() async {
    try {
      final folder = await _channel.invokeMethod<String>('pickFolder');
      return folder == null || folder.isEmpty ? null : folder;
    } on PlatformException catch (error) {
      throw DownloadFolderException(
        error.message ?? 'Could not open the folder picker',
      );
    } on MissingPluginException {
      throw const DownloadFolderException(
        'The folder picker is not available on this device',
      );
    }
  }

  @override
  Future<String> saveBytes({
    required String folder,
    required String fileName,
    required List<int> bytes,
  }) async {
    try {
      final saved = await _channel.invokeMethod<String>('saveBytes', {
        'folder': folder,
        'fileName': fileName,
        // The standard codec only sends typed data as a byte array.
        'bytes': bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
      });
      if (saved == null || saved.isEmpty) {
        throw DownloadFolderException(
          'Could not save $fileName into the chosen folder',
        );
      }
      return saved;
    } on PlatformException catch (error) {
      throw DownloadFolderException(
        error.message ?? 'Could not save $fileName into the chosen folder',
      );
    } on MissingPluginException {
      throw const DownloadFolderException(
        'The chosen folder is not available on this device',
      );
    }
  }

  @override
  Future<String?> loadPersistedFolder() async {
    try {
      final folder = await _channel.invokeMethod<String>('loadPersistedFolder');
      return folder == null || folder.isEmpty ? null : folder;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> persistFolder(String folder) async {
    try {
      await _channel.invokeMethod<void>('persistFolder', {'folder': folder});
    } on PlatformException {
      // The settings keep the folder; only the host copy is lost.
    } on MissingPluginException {
      // No channel on this host.
    }
  }
}
