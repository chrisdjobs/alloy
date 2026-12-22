import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:http/http.dart' as http;

/// Resolves free-text queries to albums and tracks with the iTunes Search API.
///
/// The API needs no key. It is only a fallback that points the audio catalog
/// search at the right album when the user types a bare track name.
final class ItunesCatalog implements CatalogSuggestionSource {
  /// Creates the resolver.
  const new({this.client, this.baseUrl = 'https://itunes.apple.com'});

  /// HTTP client to use; a fresh one is opened for every call when null.
  final http.Client? client;

  /// Overrides the iTunes host, mainly for tests.
  final String baseUrl;

  @override
  Future<Result<List<CatalogSuggestion>>> suggest(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const Ok([]);
    final httpClient = client ?? http.Client();
    try {
      final results = await Future.wait([
        _search(httpClient, trimmed, 'song'),
        _search(httpClient, trimmed, 'album'),
      ]);
      final suggestions = <CatalogSuggestion>[];
      final seen = <String>{};
      void add(CatalogSuggestion suggestion) {
        final key =
            '${suggestion.artist.toLowerCase()}\u0000'
            '${suggestion.album.toLowerCase()}\u0000'
            '${suggestion.trackTitle?.toLowerCase() ?? ''}';
        if (!seen.add(key)) return;
        suggestions.add(suggestion);
      }

      for (final item in results[0].take(2)) {
        final artist =
            _text(item['collectionArtistName']) ?? _text(item['artistName']);
        final album = _text(item['collectionName']);
        if (artist == null || album == null) continue;
        add(
          CatalogSuggestion(
            artist: artist,
            album: album,
            trackTitle: _text(item['trackName']),
          ),
        );
      }
      for (final item in results[1].take(1)) {
        final artist = _text(item['artistName']);
        final album = _text(item['collectionName']);
        if (artist == null || album == null) continue;
        add(CatalogSuggestion(artist: artist, album: album));
      }
      return Ok(List.unmodifiable(suggestions));
    } on Object catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not reach the iTunes catalog',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }

  Future<List<Map<String, dynamic>>> _search(
    http.Client client,
    String query,
    String entity,
  ) async {
    final uri = Uri.parse('$baseUrl/search').replace(
      queryParameters: {
        'term': query,
        'media': 'music',
        'entity': entity,
        'limit': '3',
      },
    );
    final response = await client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw _ItunesStatusException(response.statusCode);
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) return const [];
    final results = decoded['results'];
    if (results is! List) return const [];
    return [
      for (final item in results)
        if (item is Map) item.cast<String, dynamic>(),
    ];
  }

  String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

final class _ItunesStatusException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'iTunes responded HTTP $statusCode';
}
