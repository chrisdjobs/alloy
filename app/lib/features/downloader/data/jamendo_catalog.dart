import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:http/http.dart' as http;

/// Searches Jamendo's Creative Commons catalog for downloadable tracks.
///
/// Jamendo only exposes downloads for artists who allow them, and its MP3
/// downloads are 96 kbps or VBR, so only FLAC download URLs are accepted here.
/// A free client id from `devportal.jamendo.com` is required; without one the
/// catalog stays empty instead of hitting the API.
final class JamendoCatalog implements DownloadCatalog {
  /// Creates the catalog.
  const new({
    required this.clientId,
    this.client,
    this.baseUrl = 'https://api.jamendo.com/v3.0',
  });

  /// Jamendo client id; an empty value disables the catalog.
  final String clientId;

  /// HTTP client to use; a fresh one is opened for every search when null.
  final http.Client? client;

  /// Overrides the Jamendo API host, mainly for tests.
  final String baseUrl;

  static const _maxResults = 20;
  static const _timeout = Duration(seconds: 10);
  static const _userAgent = 'Alloy (https://github.com/dynamjobs/alloy)';

  @override
  Future<Result<DownloadSearchResults>> search(String query) async {
    final trimmed = query.trim();
    final id = clientId.trim();
    if (trimmed.isEmpty || id.isEmpty) {
      return const Ok(DownloadSearchResults());
    }
    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse('$baseUrl/tracks/').replace(
        queryParameters: {
          'client_id': id,
          'format': 'json',
          'limit': '$_maxResults',
          'search': trimmed,
          'order': 'relevance',
          'audiodlformat': 'flac',
          'include': 'musicinfo',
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
        throw _JamendoStatusException(response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) return const Ok(DownloadSearchResults());
      final rawResults = decoded['results'];
      if (rawResults is! List) return const Ok(DownloadSearchResults());

      final tracks = <DownloadTrack>[];
      for (final raw in rawResults) {
        if (raw is! Map) continue;
        final track = _trackFrom(raw.cast<String, dynamic>());
        if (track == null) continue;
        tracks.add(track);
        if (tracks.length >= _maxResults) break;
      }
      return Ok(DownloadSearchResults(tracks: List.unmodifiable(tracks)));
    } on Object catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not reach the Jamendo catalog',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }

  DownloadTrack? _trackFrom(Map<String, dynamic> raw) {
    if (raw['audiodownload_allowed'] != true) return null;
    final download = _text(raw['audiodownload']);
    if (download == null || !_isFlacDownload(download)) return null;
    final title = _text(raw['name']);
    if (title == null) return null;
    final duration = raw['duration'];
    final durationMs = duration is num && duration > 0
        ? (duration * 1000).round()
        : null;
    final yearMatch = RegExp(r'\d{4}')
        .firstMatch('${raw['releasedate'] ?? ''}');
    return DownloadTrack(
      id: 'jamendo:${raw['id']}',
      title: title,
      audioUrl: download,
      format: DownloadAudioFormat.flac,
      artist: _text(raw['artist_name']),
      album: _text(raw['album_name']),
      genre: _genre(raw['musicinfo']),
      year: yearMatch == null ? null : int.tryParse(yearMatch.group(0)!),
      trackNumber: _intValue(raw['position']),
      durationMs: durationMs,
      coverUrl: _text(raw['image']) ?? _text(raw['album_image']),
    );
  }

  String? _genre(Object? musicinfo) {
    if (musicinfo is! Map) return null;
    final tags = musicinfo['tags'];
    if (tags is! Map) return null;
    final genres = tags['genres'];
    if (genres is! List) return null;
    for (final genre in genres) {
      final text = _text(genre);
      if (text != null) return text;
    }
    return null;
  }

  bool _isFlacDownload(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final path = uri.path.toLowerCase();
    if (path.endsWith('.flac') ||
        path.endsWith('/flac') ||
        path.endsWith('/flac/')) {
      return true;
    }
    return uri.queryParameters['format']?.toLowerCase() == 'flac';
  }

  String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}

final class _JamendoStatusException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Jamendo responded HTTP $statusCode';
}
