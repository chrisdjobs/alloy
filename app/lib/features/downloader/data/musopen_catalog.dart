import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/data/internet_archive_item.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:http/http.dart' as http;

/// Searches Musopen's lossless collections hosted on the Internet Archive.
///
/// The public Musopen API only serves 256 kbps MP3 files, which are below the
/// accepted MP3 bitrate, so this catalog reads Musopen's published FLAC (and
/// one Apple Lossless) collections from the Internet Archive instead. Its
/// metadata is loaded once per catalog instance and then filtered locally.
final class MusopenCatalog implements DownloadCatalog {
  /// Creates the catalog.
  new({this.client, this.baseUrl = 'https://archive.org'});

  /// HTTP client to use; a fresh one is opened for the first load when null.
  final http.Client? client;

  /// Overrides the Internet Archive host, mainly for tests.
  final String baseUrl;

  static const _itemIds = [
    'MusopenCollectionAsFlac',
    'musopen-chopin-complete-works-flac',
    'musopen-dvd-in-lossless-flac-format',
    'MusopenChopinWaltzOp69no1',
  ];
  static const _maxTracks = 10;
  static const _timeout = Duration(seconds: 15);
  static const _userAgent = 'Alloy (https://github.com/dynamjobs/alloy)';

  Future<List<DownloadTrack>>? _tracksFuture;

  @override
  Future<Result<DownloadSearchResults>> search(String query) async {
    final tokens = _tokens(query);
    if (tokens.isEmpty) return const Ok(DownloadSearchResults());
    try {
      final tracks = await _loadTracks();
      final matches = <({DownloadTrack track, int score})>[];
      for (final track in tracks) {
        final title = _fold(track.title);
        final haystack = [
          title,
          _fold(track.artist ?? ''),
          _fold(track.album ?? ''),
          _fold(track.albumArtist ?? ''),
        ].join(' ');
        if (!tokens.every(haystack.contains)) continue;
        var score = 0;
        for (final token in tokens) {
          if (title.contains(token)) score += 2;
        }
        if (title.contains(tokens.join(' '))) score += 3;
        matches.add((track: track, score: score));
      }
      matches.sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        return a.track.title.toLowerCase().compareTo(
          b.track.title.toLowerCase(),
        );
      });
      final seen = <String>{};
      final results = <DownloadTrack>[];
      for (final match in matches) {
        final key =
            '${_fold(match.track.title)}|${_fold(match.track.artist ?? '')}';
        if (!seen.add(key)) continue;
        results.add(match.track);
        if (results.length >= _maxTracks) break;
      }
      return Ok(DownloadSearchResults(tracks: List.unmodifiable(results)));
    } on Object catch (error, stackTrace) {
      Logger.debug('Musopen catalog search failed: $error');
      return Err(
        Failure.io(
          message: 'Could not reach the Musopen collection',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  Future<List<DownloadTrack>> _loadTracks() {
    final existing = _tracksFuture;
    if (existing != null) return existing;
    final future = _fetchTracks();
    _tracksFuture = future;
    return _clearCacheOnError(future);
  }

  Future<List<DownloadTrack>> _clearCacheOnError(
    Future<List<DownloadTrack>> future,
  ) async {
    try {
      return await future;
    } on Object {
      if (identical(_tracksFuture, future)) _tracksFuture = null;
      rethrow;
    }
  }

  Future<List<DownloadTrack>> _fetchTracks() async {
    final httpClient = client ?? http.Client();
    try {
      final loaded = await Future.wait([
        for (final identifier in _itemIds) _fetchItem(httpClient, identifier),
      ]);
      final tracks = <DownloadTrack>[];
      Object? lastError;
      StackTrace? lastStackTrace;
      var failures = 0;
      for (final item in loaded) {
        tracks.addAll(item.tracks);
        if (item.error != null) {
          failures++;
          lastError = item.error;
          lastStackTrace = item.stackTrace;
        }
      }
      if (tracks.isEmpty && failures == _itemIds.length) {
        Error.throwWithStackTrace(
          lastError ?? Exception('No Musopen item could be loaded'),
          lastStackTrace ?? StackTrace.current,
        );
      }
      return List.unmodifiable(tracks);
    } finally {
      if (client == null) httpClient.close();
    }
  }

  Future<({List<DownloadTrack> tracks, Object? error, StackTrace? stackTrace})>
  _fetchItem(http.Client client, String identifier) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/metadata/${Uri.encodeComponent(identifier)}',
      );
      final response = await client
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'User-Agent': _userAgent,
            },
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw _MusopenStatusException(response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected Internet Archive payload');
      }
      final payload = _withFolderMetadata(decoded);
      final entry = parseArchiveItem(
        identifier: identifier,
        payload: payload,
        baseUrl: baseUrl,
      );
      final tracks = switch (entry) {
        null => const <DownloadTrack>[],
        ArchiveAlbumEntry(:final album) => album.tracks,
        ArchiveTrackEntry(:final track) => [track],
      };
      return (tracks: tracks, error: null, stackTrace: null);
    } on Object catch (error, stackTrace) {
      Logger.debug('Could not load Musopen item $identifier: $error');
      return (
        tracks: const <DownloadTrack>[],
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Map<String, dynamic> _withFolderMetadata(Map<String, dynamic> payload) {
    final rawFiles = payload['files'];
    if (rawFiles is! List) return payload;
    final patched = <Map<String, dynamic>>[];
    for (final raw in rawFiles) {
      if (raw is! Map) continue;
      final file = raw.cast<String, dynamic>();
      final work = _workFolder('${file['name'] ?? ''}');
      if (work != null) {
        final composer = _composerFromFolder(work);
        if (_text(file['artist']) == null && composer != null) {
          file['artist'] = composer;
        }
        if (_text(file['album']) == null) file['album'] = work;
      }
      patched.add(file);
    }
    return {...payload, 'files': patched};
  }

  String? _workFolder(String name) {
    final slash = name.lastIndexOf('/');
    if (slash <= 0) return null;
    final folder = name.substring(0, slash).split('/').last.trim();
    return folder.isEmpty ? null : folder;
  }

  String? _composerFromFolder(String folder) {
    final separator = folder.indexOf(' - ');
    if (separator <= 0) return null;
    final composer = folder.substring(0, separator).trim();
    return composer.isEmpty ? null : composer;
  }

  List<String> _tokens(String value) {
    return _fold(value)
        .split(RegExp('[^a-z0-9]+'))
        .where((token) {
          return token.isNotEmpty;
        })
        .toList(growable: false);
  }

  String _fold(String value) {
    final buffer = StringBuffer();
    for (final rune in value.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_diacritics[char] ?? char);
    }
    return buffer.toString();
  }

  String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

final class _MusopenStatusException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Internet Archive responded HTTP $statusCode';
}

const Map<String, String> _diacritics = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'æ': 'ae',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'œ': 'oe',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ß': 'ss',
};
