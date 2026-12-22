import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/platform/dart_io_lossless_file_store.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/lossless_downloader.dart';
import 'package:alloy/models/download_result.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haudiotagger/haudiotagger.dart';
import 'package:path/path.dart' as p;

const _audioUrl = 'https://example.test/audio.flac';
const _coverUrl = 'https://example.test/cover.jpg';
const _flacBytes = [0x66, 0x4C, 0x61, 0x43, 0x00, 0x00, 0x00, 0x22];
const _coverBytes = [0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10];

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('alloy_downloader_');
  });

  tearDown(() async {
    if (directory.existsSync()) await directory.delete(recursive: true);
  });

  LosslessDownloader buildDownloader({
    required Map<String, _Reply> routes,
    required List<(String, Tag)> written,
  }) {
    final dio = Dio()..httpClientAdapter = _FakeAdapter(routes);
    return LosslessDownloader(
      files: DartIoLosslessFileStore(publicDirectory: directory.path),
      dio: dio,
      retryDelay: Duration.zero,
      writeTags: (path, tag) async => written.add((path, tag)),
    );
  }

  test('downloads the FLAC and embeds tags, cover and synced lyrics', () async {
    final written = <(String, Tag)>[];
    final progress = <(int, int)>[];
    void recordProgress(int received, int total) {
      progress.add((received, total));
    }

    final downloader = buildDownloader(
      routes: {
        _audioUrl: const _Reply(_flacBytes, contentType: 'audio/flac'),
        _coverUrl: const _Reply(_coverBytes, contentType: 'image/jpeg'),
      },
      written: written,
    );

    final result = await downloader.downloadAndTag(
      audioUrl: _audioUrl,
      format: DownloadAudioFormat.flac,
      coverUrl: _coverUrl,
      lrcContent: '[00:12.34] Hola\n[00:15.00] Mundo',
      tags: {
        'TITLE': 'Song',
        'ARTIST': 'Artist',
        'ALBUM': 'Album',
        'TRACKNUMBER': '3',
        'DATE': '2024',
        'GENRE': 'Pop',
      },
      stagingDirectory: directory.path,
      onProgress: recordProgress,
    );

    expect(result.success, isTrue);
    expect(result.warnings, isEmpty);
    expect(result.failureKind, isNull);
    expect(result.errorMessage, isNull);
    expect(
      result.filePath,
      p.join(directory.path, 'Alloy', 'Artist - Song.flac'),
    );
    expect(result.fileSizeBytes, _flacBytes.length);

    final saved = File(result.filePath!);
    expect(saved.existsSync(), isTrue);
    expect(saved.readAsBytesSync(), _flacBytes);
    expect(
      File(p.join(directory.path, 'Artist - Song.part')).existsSync(),
      isFalse,
    );
    expect(progress, isNotEmpty);
    expect(progress.last.$2, _flacBytes.length);

    expect(written, hasLength(1));
    final (path, tag) = written.single;
    // Tags are written on the staged copy before it is published.
    expect(path, p.join(directory.path, 'Artist - Song.flac'));
    expect(tag.title, 'Song');
    expect(tag.trackArtist, 'Artist');
    expect(tag.album, 'Album');
    expect(tag.trackNumber, 3);
    expect(tag.year, 2024);
    expect(tag.genre, 'Pop');
    expect(tag.lyrics, '[00:12.34] Hola\n[00:15.00] Mundo');
    expect(tag.pictures, hasLength(1));
    final picture = tag.pictures.single;
    expect(picture.pictureType, PictureType.coverFront);
    expect(picture.mimeType, MimeType.jpeg);
    expect(picture.bytes, _coverBytes);
  });

  test('fails clearly when the server answers with HTML', () async {
    final written = <(String, Tag)>[];
    final downloader = buildDownloader(
      routes: {
        _audioUrl: _Reply(
          '<!DOCTYPE html><html><body>Not found</body></html>'.codeUnits,
          contentType: 'text/html',
        ),
      },
      written: written,
    );

    final result = await downloader.downloadAndTag(
      audioUrl: _audioUrl,
      format: DownloadAudioFormat.flac,
      coverUrl: '',
      lrcContent: '',
      tags: const {'TITLE': 'Broken', 'ARTIST': 'Nobody'},
      stagingDirectory: directory.path,
    );

    expect(result.success, isFalse);
    expect(result.failureKind, DownloadFailureKind.notAudio);
    expect(result.errorMessage, contains('HTML'));
    expect(result.filePath, isNull);
    expect(written, isEmpty);
    expect(directory.listSync(), isEmpty);
  });

  test('saves the FLAC without lyrics when the LRC is empty', () async {
    final written = <(String, Tag)>[];
    final downloader = buildDownloader(
      routes: {_audioUrl: const _Reply(_flacBytes, contentType: 'audio/flac')},
      written: written,
    );

    final result = await downloader.downloadAndTag(
      audioUrl: _audioUrl,
      format: DownloadAudioFormat.flac,
      coverUrl: '',
      lrcContent: '   ',
      tags: const {'TITLE': 'Instrumental', 'ARTIST': 'Artist'},
      stagingDirectory: directory.path,
    );

    expect(result.success, isTrue);
    expect(
      result.filePath,
      p.join(directory.path, 'Alloy', 'Artist - Instrumental.flac'),
    );
    expect(result.warnings, [DownloadWarning.lyricsSkipped]);
    expect(written.single.$2.lyrics, isNull);
    expect(written.single.$2.pictures, isEmpty);
  });
}

final class _Reply {
  const new(this.bytes, {this.contentType});

  final List<int> bytes;
  final String? contentType;
}

final class _FakeAdapter implements HttpClientAdapter {
  new(this.routes);

  final Map<String, _Reply> routes;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final reply = routes[options.uri.toString()];
    if (reply == null) {
      return ResponseBody.fromString(
        'not found',
        404,
        headers: {
          Headers.contentTypeHeader: ['text/plain'],
          Headers.contentLengthHeader: ['9'],
        },
      );
    }
    return ResponseBody.fromBytes(
      reply.bytes,
      200,
      headers: {
        Headers.contentLengthHeader: ['${reply.bytes.length}'],
        if (reply.contentType case final type?)
          Headers.contentTypeHeader: [type],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
