import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The host could not open the folder picker or write into the folder.
final class DownloadFolderException implements Exception {
  /// Creates a failure with a [message] the UI can show.
  const new(this.message);

  /// Human readable reason of the failure.
  final String message;

  @override
  String toString() => message;
}

/// Picks and writes into the folder audio downloads are saved in.
///
/// Desktop hosts write straight to a path; Android writes through the storage
/// access framework, where the folder is a persisted content URI and the host
/// channel creates the subfolders and streams bytes through `ContentResolver`.
abstract interface class DownloadFolderStore {
  /// Opens the host's folder picker and returns the chosen folder, or `null`
  /// when the listener cancels.
  Future<String?> pickFolder();

  /// Writes [bytes] as [fileName] inside [folder] and returns where it landed.
  ///
  /// [fileName] is relative to [folder] and may carry `/`-separated
  /// subfolders, which are created when missing.
  Future<String> saveBytes({
    required String folder,
    required String fileName,
    required List<int> bytes,
  });

  /// Returns the folder the host remembered, or `null` when there is none.
  Future<String?> loadPersistedFolder();

  /// Remembers [folder] in the host's own storage.
  Future<void> persistFolder(String folder);
}

/// [DownloadFolderStore] for hosts without a writable folder picker and tests.
final class UnsupportedDownloadFolderStore implements DownloadFolderStore {
  /// Creates the unsupported store.
  const new();

  @override
  Future<String?> pickFolder() async => null;

  @override
  Future<String> saveBytes({
    required String folder,
    required String fileName,
    required List<int> bytes,
  }) async {
    throw UnsupportedError(
      'Custom download folders are not supported on this platform',
    );
  }

  @override
  Future<String?> loadPersistedFolder() async => null;

  @override
  Future<void> persistFolder(String folder) async {}
}

/// Picks and writes into the folder the listener chose for downloads;
/// bootstrap overrides it with the platform backend (SAF on Android,
/// `dart:io` on desktop hosts).
final downloadFolderStoreProvider = Provider<DownloadFolderStore>((ref) {
  return const UnsupportedDownloadFolderStore();
});
