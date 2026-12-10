import 'dart:convert';
import 'dart:io';

import 'package:alloy/core/platform/dart_io_file_downloader.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory cache;
  final bytes = utf8.encode('an APK with a known hash');

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('alloy-updates');
  });

  tearDown(() async {
    if (cache.existsSync()) await cache.delete(recursive: true);
  });

  DartIoFileDownloader downloaderFor(List<int> body) {
    return DartIoFileDownloader(
      client: MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          Stream.value(body),
          200,
          contentLength: body.length,
        );
      }),
      directory: () async => cache,
    );
  }

  File file() =>
      File(p.join(cache.path, 'updates', 'alloy-1.0.0-arm64-v8a.apk'));

  test('keeps the APK when the sha256 matches', () async {
    final result = await downloaderFor(bytes).download(
      url: Uri.parse('https://example.test/alloy-1.0.0-arm64-v8a.apk'),
      fileName: 'alloy-1.0.0-arm64-v8a.apk',
      sha256: sha256.convert(bytes).toString(),
      sizeBytes: bytes.length,
    );

    expect(result.isOk, isTrue);
    expect(file().existsSync(), isTrue);
    expect(file().readAsBytesSync(), bytes);
    expect(p.basename(result.valueOrNull!), 'alloy-1.0.0-arm64-v8a.apk');
  });

  test('deletes the APK when the sha256 does not match', () async {
    final result = await downloaderFor(bytes).download(
      url: Uri.parse('https://example.test/alloy-1.0.0-arm64-v8a.apk'),
      fileName: 'alloy-1.0.0-arm64-v8a.apk',
      sha256: 'a' * 64,
      sizeBytes: bytes.length,
    );

    expect(result.isErr, isTrue);
    expect(file().existsSync(), isFalse);
  });

  test('deletes the partial APK when the download is cancelled', () async {
    final result = await downloaderFor(bytes).download(
      url: Uri.parse('https://example.test/alloy-1.0.0-arm64-v8a.apk'),
      fileName: 'alloy-1.0.0-arm64-v8a.apk',
      sha256: sha256.convert(bytes).toString(),
      sizeBytes: bytes.length,
      isCancelled: () => true,
    );

    expect(result.isErr, isTrue);
    expect(file().existsSync(), isFalse);
  });

  test('reports the progress of every chunk', () async {
    final progress = <int>[];
    await downloaderFor(bytes).download(
      url: Uri.parse('https://example.test/alloy-1.0.0-arm64-v8a.apk'),
      fileName: 'alloy-1.0.0-arm64-v8a.apk',
      sha256: sha256.convert(bytes).toString(),
      sizeBytes: bytes.length,
      onProgress: (received, total) => progress.add(received),
    );

    expect(progress, [bytes.length]);
  });
}
