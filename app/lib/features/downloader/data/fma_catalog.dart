import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:http/http.dart' as http;

/// Searches the Free Music Archive's public catalog for downloadable tracks.
///
/// FMA is a curated library of Creative Commons music. Its search page embeds
/// the track metadata of every row, while the public `/stream/` endpoint
/// redirects to the hosted file. Most hosted files are MP3, so each candidate
/// is probed and only files whose size and duration prove 320 kbps (or
/// lossless FLAC) are offered; lower-bitrate MP3s are skipped.
final class FmaCatalog implements DownloadCatalog {
  /// Creates the catalog.
  const new({this.client, this.baseUrl = 'https://freemusicarchive.org'});

  /// HTTP client to use; a fresh one is opened for every search when null.
  final http.Client? client;

  /// Overrides the FMA host, mainly for tests.
  final String baseUrl;

  static const _maxCandidates = 12;
  static const _maxTracks = 10;
  static const _htmlTimeout = Duration(seconds: 12);
  static const _probeTimeout = Duration(seconds: 8);
  static const _userAgent = 'Alloy (https://github.com/dynamjobs/alloy)';
  static const _minBitrateKbps = 300;

  @override
  Future<Result<DownloadSearchResults>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const Ok(DownloadSearchResults());
    final httpClient = client ?? http.Client();
    try {
      final uri = Uri.parse('$baseUrl/search')
          .replace(queryParameters: {'quicksearch': trimmed});
      final response = await httpClient
          .get(
            uri,
            headers: const {'Accept': 'text/html', 'User-Agent': _userAgent},
          )
          .timeout(_htmlTimeout);
      if (response.statusCode != 200) {
        throw _FmaStatusException(response.statusCode);
      }
      final rows = _parseRows(utf8.decode(response.bodyBytes));
      if (rows.isEmpty) return const Ok(DownloadSearchResults());

      final probes = await Future.wait([
        for (final row in rows.take(_maxCandidates)) _probe(httpClient, row),
      ]);
      final tracks = <DownloadTrack>[];
      for (final probe in probes) {
        if (probe == null) continue;
        tracks.add(probe);
        if (tracks.length >= _maxTracks) break;
      }
      return Ok(DownloadSearchResults(tracks: List.unmodifiable(tracks)));
    } on Object catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not reach the Free Music Archive catalog',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }

  List<_FmaRow> _parseRows(String html) {
    final pattern = RegExp("data-track-info='([^']+)'");
    final matches = pattern.allMatches(html).toList(growable: false);
    final rows = <_FmaRow>[];
    for (var index = 0; index < matches.length; index++) {
      final match = matches[index];
      final rawJson = _decodeEntities(match.group(1)!);
      final Object? decoded;
      try {
        decoded = jsonDecode(rawJson);
      } on FormatException {
        continue;
      }
      if (decoded is! Map) continue;
      final data = decoded.cast<String, dynamic>();
      final id = _text(data['id']);
      final title = _text(data['title']);
      final playbackUrl = _text(data['playbackUrl']);
      if (id == null || title == null || playbackUrl == null) continue;
      final uri = Uri.tryParse(playbackUrl);
      if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
        continue;
      }
      final nextStart = index + 1 < matches.length
          ? matches[index + 1].start
          : null;
      final blockEnd = nextStart ?? (match.end + 12000).clamp(0, html.length);
      final block = html.substring(match.end, blockEnd);
      rows.add(
        _FmaRow(
          id: id,
          title: title,
          artist: _text(data['artistName']),
          playbackUrl: playbackUrl,
          album: _anchorText(block, 'ptxt-album'),
          genre: _anchorText(block, 'ptxt-genre'),
          durationMs: _durationMs(block),
        ),
      );
    }
    return rows;
  }

  Future<DownloadTrack?> _probe(http.Client client, _FmaRow row) async {
    final durationMs = row.durationMs;
    if (durationMs == null || durationMs <= 0) return null;
    try {
      final response = await client
          .head(
            Uri.parse(row.playbackUrl),
            headers: const {'User-Agent': _userAgent},
          )
          .timeout(_probeTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final contentType = (response.headers['content-type'] ?? '')
          .toLowerCase();
      final headerLength = int.tryParse(
        response.headers['content-length'] ?? '',
      );
      final responseLength = response.contentLength;
      final sizeBytes =
          headerLength ??
          (responseLength != null && responseLength > 0
              ? responseLength
              : null);
      if (sizeBytes == null || sizeBytes <= 0) return null;

      final DownloadAudioFormat format;
      if (contentType.contains('flac')) {
        format = DownloadAudioFormat.flac;
      } else if (contentType.contains('mpeg') || contentType.contains('mp3')) {
        final kbps = (sizeBytes * 8 / (durationMs / 1000) / 1000).round();
        if (kbps < _minBitrateKbps) return null;
        format = DownloadAudioFormat.mp3_320;
      } else {
        return null;
      }
      return DownloadTrack(
        id: 'fma:${row.id}',
        title: row.title,
        audioUrl: row.playbackUrl,
        format: format,
        artist: row.artist,
        album: row.album,
        albumArtist: row.artist,
        genre: row.genre,
        durationMs: durationMs,
        sizeBytes: sizeBytes,
      );
    } on Object {
      return null;
    }
  }

  String? _anchorText(String block, String marker) {
    final match = RegExp('$marker[\\s\\S]{0,300}?<a[^>]*>([\\s\\S]*?)</a>')
        .firstMatch(block);
    final raw = match?.group(1);
    if (raw == null) return null;
    return _text(_decodeEntities(raw.replaceAll(RegExp('<[^>]+>'), ' ')));
  }

  int? _durationMs(String block) {
    final match = RegExp(
      r'class="[^"]*align-self-end[^"]*"[^>]*>\s*'
      r'([0-9]{1,2}(?::[0-9]{2}){1,2})\s*</span>',
    ).firstMatch(block);
    final raw = match?.group(1);
    if (raw == null) return null;
    final parts = raw.split(':').map(int.tryParse).toList(growable: false);
    if (parts.contains(null)) return null;
    var seconds = 0;
    for (final part in parts) {
      seconds = seconds * 60 + part!;
    }
    return seconds > 0 ? seconds * 1000 : null;
  }

  String _decodeEntities(String value) {
    return value
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&');
  }

  String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

final class _FmaRow {
  const new({
    required this.id,
    required this.title,
    required this.playbackUrl,
    this.artist,
    this.album,
    this.genre,
    this.durationMs,
  });

  final String id;
  final String title;
  final String playbackUrl;
  final String? artist;
  final String? album;
  final String? genre;
  final int? durationMs;
}

final class _FmaStatusException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Free Music Archive responded HTTP $statusCode';
}
