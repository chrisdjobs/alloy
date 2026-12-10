import 'package:alloy/core/result.dart';

/// Bytes received and expected during a file download.
typedef DownloadProgress = void Function(int received, int total);

/// Downloads a file into the app cache and verifies its SHA-256.
///
/// Lives in `core/platform` so the updater keeps `dart:io` out of its layers;
/// tests point the cache at a temporary folder.
abstract interface class FileDownloader {
  /// Downloads [url] as [fileName] and returns the absolute path.
  ///
  /// A file whose hash is not [sha256] is deleted before the error is
  /// returned, and so is a download that stops because [isCancelled] turns
  /// true. [onProgress] receives the bytes so far and the expected total (0
  /// when unknown).
  Future<Result<String>> download({
    required Uri url,
    required String fileName,
    required String sha256,
    required int sizeBytes,
    DownloadProgress? onProgress,
    bool Function()? isCancelled,
  });
}
