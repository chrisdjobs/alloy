import 'dart:async';
import 'dart:io';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/file_downloader.dart';
import 'package:alloy/core/result.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// [FileDownloader] writing into the `updates` folder of the app cache.
///
/// The cache is temporary: Android may reclaim it when the device runs out of
/// space, and uninstalling the app removes it. A finished download is short
/// lived anyway; the APK moves to the system installer as soon as it exists.
final class DartIoFileDownloader implements FileDownloader {
  /// Creates the downloader; [directory] defaults to the app cache.
  new({required this.client, Future<Directory> Function()? directory})
    : _directory = directory ?? getTemporaryDirectory;

  /// HTTP client used for the transfer.
  final http.Client client;

  final Future<Directory> Function() _directory;

  @override
  Future<Result<String>> download({
    required Uri url,
    required String fileName,
    required String sha256,
    required int sizeBytes,
    DownloadProgress? onProgress,
    bool Function()? isCancelled,
  }) async {
    File? file;
    try {
      final directory = await _directory();
      final folder = Directory(p.join(directory.path, 'updates'));
      await folder.create(recursive: true);
      file = File(p.join(folder.path, fileName));
      if (file.existsSync()) await file.delete();

      final response = await client.send(http.Request('GET', url));
      if (response.statusCode != 200) {
        return Err(
          Failure.io(
            message: 'The download answered HTTP ${response.statusCode}',
          ),
        );
      }

      final total = response.contentLength ?? sizeBytes;
      final digestSink = _DigestCollector();
      final hasher = crypto.sha256.startChunkedConversion(digestSink);
      var received = 0;
      var cancelled = false;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          if (isCancelled?.call() ?? false) {
            cancelled = true;
            break;
          }
          sink.add(chunk);
          hasher.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
      if (cancelled) {
        await _deleteQuietly(file);
        return const Err(Failure.io(message: 'The download was cancelled'));
      }

      hasher.close();
      if (digestSink.value.toString() != sha256.toLowerCase()) {
        await _deleteQuietly(file);
        return const Err(
          Failure.io(message: 'The file does not match the published sha256'),
        );
      }
      return Ok(file.path);
    } on Exception catch (error, stackTrace) {
      if (file != null) await _deleteQuietly(file);
      return Err(
        Failure.io(
          message: 'The download failed',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

/// Removes [file] without hiding the original failure.
Future<void> _deleteQuietly(File file) async {
  try {
    if (file.existsSync()) await file.delete();
  } on FileSystemException {
    // The cache may already be gone; there is nothing left to clean up.
  }
}

/// Collects the single digest that `Hash.startChunkedConversion` emits.
///
/// The `crypto` package does not export its own `DigestSink`, so the hasher
/// gets this minimal one instead.
final class _DigestCollector implements Sink<crypto.Digest> {
  late crypto.Digest _value;

  crypto.Digest get value => _value;

  @override
  void add(crypto.Digest value) => _value = value;

  @override
  void close() {}
}
