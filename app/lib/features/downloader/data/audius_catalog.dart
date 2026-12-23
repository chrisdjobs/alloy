import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:http/http.dart' as http;

/// Searches Audius for tracks its artists enabled for free download.
///
/// The public API needs no key. Tracks that are gated, require following the
/// artist or do not allow downloads are skipped. Audius streams every track as
/// a 320 kbps MP3, so each candidate is probed first and only streams whose
/// size proves that bitrate are returned.
final class AudiusCatalog implements DownloadCatalog {
  /// Creates the catalog.
  const new({this.client, this.baseUrl = 'https://api.audius.co/v1'});

  /// HTTP client to use; a fresh one is opened for every search when null.
  final http.Client? client;

  /// Overrides the Audius API host, mainly for tests.
  final String baseUrl;

  static const _appName = 'Alloy';
  static const _searchLimit = 50;
  static const _maxCandidates = 12;
  static const _maxTracks = 10;
  static const _timeout = Duration(seconds: 10);
  static const _probeTimeout = Duration(seconds: 8);
  static const _userAgent = 'Alloy (https://github.com/dynamjobs/alloy)';
  static const _minBitrateKbps = 300;

  @override
  Future<Result<DownloadSearchResults>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const Ok(DownloadSearchResults());
    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse('$baseUrl/tracks/search').replace(
        queryParameters: {
          'query': trimmed,
          'limit': '$_searchLimit',
          'app_name': _appName,
        },
      );
      final response = await httpClient
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'User-Agent': _userAgent,
            },
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw _AudiusStatusException(response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) return const Ok(DownloadSearchResults());
      final rawTracks = decoded['data'];
      if (rawTracks is! List) return const Ok(DownloadSearchResults());

      final candidates = <Map<String, dynamic>>[];
      for (final raw in rawTracks) {
        if (raw is! Map) continue;
        final track = raw.cast<String, dynamic>();
        if (!_isFreeDownload(track)) continue;
        candidates.add(track);
        if (candidates.length >= _maxCandidates) break;
      }
      if (candidates.isEmpty) return const Ok(DownloadSearchResults());

      final probes = await Future.wait([
        for (final track in candidates) _probe(httpClient, track),
      ]);
      final tracks = <DownloadTrack>[];
      for (final track in probes) {
        if (track == null) continue;
        tracks.add(track);
        if (tracks.length >= _maxTracks) break;
      }
      return Ok(DownloadSearchResults(tracks: List.unmodifiable(tracks)));
    } on Object catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not reach the Audius catalog',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }

  bool _isFreeDownload(Map<String, dynamic> track) {
    if (track['is_downloadable'] != true) return false;
    if (track['is_download_gated'] == true) return false;
    final conditions = track['download_conditions'];
    if (conditions is Map && conditions.isNotEmpty) return false;
    final access = track['access'];
    if (access is! Map || access['download'] != true) return false;
    if (access['stream'] != true) return false;
    final download = track['download'];
    if (download is! Map) return false;
    final url = download['url'];
    return url is String && url.trim().isNotEmpty;
  }

  Future<DownloadTrack?> _probe(
    http.Client client,
    Map<String, dynamic> track,
  ) async {
    final id = _text(track['id']);
    final title = _text(track['title']);
    final duration = track['duration'];
    final durationMs = duration is num && duration > 0
        ? (duration * 1000).round()
        : null;
    if (id == null || title == null || durationMs == null) return null;
    try {
      final streamUri = _streamUri(id);
      final sizeBytes = await _probeSize(client, streamUri);
      if (sizeBytes == null || sizeBytes <= 0) return null;
      final kbps = (sizeBytes * 8 / (durationMs / 1000) / 1000).round();
      if (kbps < _minBitrateKbps) return null;
      final user = track['user'];
      final artist = user is Map ? _text(user['name']) : null;
      final yearMatch = RegExp(r'\d{4}')
          .firstMatch('${track['release_date'] ?? ''}');
      return DownloadTrack(
        id: 'audius:$id',
        title: title,
        audioUrl: streamUri.toString(),
        format: DownloadAudioFormat.mp3_320,
        artist: artist ?? (user is Map ? _text(user['handle']) : null),
        genre: _text(track['genre']),
        year: yearMatch == null ? null : int.tryParse(yearMatch.group(0)!),
        durationMs: durationMs,
        sizeBytes: sizeBytes,
        coverUrl: _artworkUrl(track['artwork']),
      );
    } on Object {
      return null;
    }
  }

  Uri _streamUri(String id) {
    return Uri.parse('$baseUrl/tracks/$id/stream')
        .replace(queryParameters: const {'app_name': _appName});
  }

  Future<int?> _probeSize(http.Client client, Uri uri) async {
    final request = http.Request('GET', uri)
      ..headers.addAll(const {'User-Agent': _userAgent, 'Range': 'bytes=0-0'});
    final response = await client.send(request).timeout(_probeTimeout);
    try {
      if (response.statusCode != 200 && response.statusCode != 206) {
        return null;
      }
      final contentRange = response.headers['content-range'];
      if (contentRange != null) {
        final slash = contentRange.lastIndexOf('/');
        if (slash != -1) {
          return int.tryParse(contentRange.substring(slash + 1).trim());
        }
      }
      return response.contentLength;
    } finally {
      try {
        await response.stream.listen(null).cancel();
      } on Object {
        // The body is a single byte; a cancel error must not hide the header.
      }
    }
  }

  String? _artworkUrl(Object? artwork) {
    if (artwork is! Map) return null;
    for (final size in const ['480x480', '1000x1000', '150x150']) {
      final url = _text(artwork[size]);
      if (url != null) return url;
    }
    return null;
  }

  String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

final class _AudiusStatusException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Audius responded HTTP $statusCode';
}
