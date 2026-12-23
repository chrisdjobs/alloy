import 'dart:async';
import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/data/internet_archive_item.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:http/http.dart' as http;

/// Searches Internet Archive audio items for playable tracks and albums.
///
/// A direct search requires every significant word of the query in the item
/// title or creator. When the query is a bare track name, [suggestions]
/// resolves it to an album and the catalog searches that album, deriving the
/// matching track from its file list. Items that offer a native 320 kbps MP3
/// rank first, then lossless, then the remaining formats, when their relevance
/// is the same.
final class InternetArchiveCatalog implements DownloadCatalog {
  /// Creates the catalog.
  const new({
    this.client,
    this.suggestions,
    this.baseUrl = 'https://archive.org',
  });

  /// HTTP client to use; a fresh one is opened for every search when null.
  final http.Client? client;

  /// Resolves bare track names to albums; optional.
  final CatalogSuggestionSource? suggestions;

  /// Overrides the Internet Archive host, mainly for tests.
  final String baseUrl;

  static const _maxCandidates = 10;
  static const _maxAlbums = 10;
  static const _maxTracks = 10;
  static const _maxDerivedTracks = 8;
  static const _suggestionTimeout = Duration(seconds: 6);
  static const _userAgent = 'Alloy (https://github.com/dynamjobs/alloy)';

  @override
  Future<Result<DownloadSearchResults>> search(String query) async {
    final trimmed = query.trim();
    final rawTokens = _rawTokens(trimmed);
    final matchTokens = _foldTokens(trimmed);
    if (rawTokens.isEmpty) return const Ok(DownloadSearchResults());

    final httpClient = client ?? http.Client();
    try {
      final directFuture = _searchItems(httpClient, rawTokens);
      final suggestionFuture = suggestions?.suggest(trimmed);
      final docs = await directFuture;
      final suggested = suggestionFuture == null
          ? const <CatalogSuggestion>[]
          : (await suggestionFuture).valueOrNull ?? const <CatalogSuggestion>[];
      final resolved = await _resolveSuggestions(httpClient, suggested);

      final candidates = _rank(
        docs: docs,
        resolved: resolved,
        tokens: matchTokens,
      );
      if (candidates.isEmpty) return const Ok(DownloadSearchResults());

      final entries = await Future.wait([
        for (final candidate in candidates.take(_maxCandidates))
          _fetchEntry(httpClient, candidate.identifier),
      ]);

      final albumsByKey = <String, DownloadAlbum>{};
      final singleTracks = <DownloadTrack>[];
      for (final entry in entries) {
        switch (entry) {
          case null:
            continue;
          case ArchiveAlbumEntry(:final album):
            final key = _dedupeKey([album.title, album.artist]);
            final existing = albumsByKey[key];
            if (existing == null || _preferAlbum(album, existing)) {
              albumsByKey[key] = album;
            }
          case ArchiveTrackEntry(:final track):
            singleTracks.add(track);
        }
      }
      final albums = albumsByKey.values.toList(growable: false);

      final derivedIds = <String>{};
      final derived = <DownloadTrack>[];
      for (final album in albums) {
        for (final track in album.tracks) {
          if (derived.length >= _maxDerivedTracks) break;
          if (_matchesTrack(track, matchTokens) && derivedIds.add(track.id)) {
            derived.add(track);
          }
        }
      }
      final tracksByKey = <String, DownloadTrack>{};
      for (final track in [...derived, ...singleTracks]) {
        final key = _dedupeKey([track.title, track.artist]);
        final existing = tracksByKey[key];
        if (existing == null || _preferTrack(track, existing)) {
          tracksByKey[key] = track;
        }
      }
      final tracks = tracksByKey.values
          .take(_maxTracks)
          .toList(growable: false);

      return Ok(
        DownloadSearchResults(
          albums: List.unmodifiable(albums.take(_maxAlbums)),
          tracks: List.unmodifiable(tracks),
        ),
      );
    } on Object catch (error, stackTrace) {
      Logger.warning('Internet Archive search failed: $error');
      return Err(
        Failure.io(
          message: 'The catalog search failed',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }

  Future<List<_ItemDoc>> _searchItems(http.Client client, List<String> tokens) {
    final significant = _significantTokens(tokens);
    final matchTokens = significant.isEmpty ? tokens : significant;
    final clauses = <String>[
      for (final token in matchTokens)
        '(title:("${_escape(token)}") OR creator:("${_escape(token)}"))',
    ];
    final query = '${clauses.join(' AND ')} AND mediatype:audio';
    return _searchDocs(client, query, rows: 40);
  }

  Future<List<_ResolvedDoc>> _resolveSuggestions(
    http.Client client,
    List<CatalogSuggestion> suggestions,
  ) async {
    final usable = suggestions
        .where((suggestion) => !_isCompilationArtist(suggestion.artist))
        .take(3);
    if (usable.isEmpty) return const [];
    final results = await Future.wait([
      for (final suggestion in usable)
        _resolveSuggestion(
          client,
          suggestion,
        ).timeout(_suggestionTimeout, onTimeout: () => const []),
    ]);
    return [for (final docs in results) ...docs];
  }

  Future<List<_ResolvedDoc>> _resolveSuggestion(
    http.Client client,
    CatalogSuggestion suggestion,
  ) async {
    final weight = suggestion.trackTitle != null ? 3.0 : 1.0;
    final albumTokens = _foldTokens(_cleanAlbumQuery(suggestion.album));
    try {
      for (final artist in _artistVariants(suggestion.artist)) {
        final escapedArtist = _escape(artist);
        final escapedAlbum = _escape(suggestion.album);
        final exactFuture = _searchDocs(
          client,
          'creator:("$escapedArtist") AND title:("$escapedAlbum") '
          'AND mediatype:audio',
          rows: 3,
        );
        final byArtistFuture = _searchDocs(
          client,
          'creator:("$escapedArtist") AND mediatype:audio',
          rows: 40,
        );
        final exact = await exactFuture;
        final byArtist = await byArtistFuture;
        final merged = <String, ({double score, _ItemDoc doc})>{};
        void add(_ItemDoc doc, double score) {
          final existing = merged[doc.identifier];
          if (existing == null || score > existing.score) {
            merged[doc.identifier] = (score: score, doc: doc);
          }
        }

        for (final doc in exact) {
          add(doc, 1);
        }
        for (final doc in byArtist) {
          final score = _titleSimilarity(doc, albumTokens);
          if (score >= 0.6) add(doc, score);
        }
        if (merged.isEmpty) continue;
        final ranked = merged.values.toList()
          ..sort((a, b) {
            final byScore = b.score.compareTo(a.score);
            if (byScore != 0) return byScore;
            final byFormat = _formatRank(a.doc).compareTo(_formatRank(b.doc));
            if (byFormat != 0) return byFormat;
            return b.doc.downloads.compareTo(a.doc.downloads);
          });
        return [
          for (final entry in ranked.take(3)) _ResolvedDoc(entry.doc, weight),
        ];
      }
    } on Object catch (error) {
      Logger.debug(
        'Could not resolve "${suggestion.artist} - ${suggestion.album}": '
        '$error',
      );
    }
    return const [];
  }

  Future<List<_ItemDoc>> _searchDocs(
    http.Client client,
    String query, {
    required int rows,
  }) async {
    final uri = Uri.parse('$baseUrl/advancedsearch.php').replace(
      queryParameters: {
        'q': query,
        'fl[]': [
          'identifier',
          'title',
          'creator',
          'year',
          'downloads',
          'format',
        ],
        'rows': '$rows',
        'page': '1',
        'output': 'json',
        'sort[]': 'downloads desc',
      },
    );
    final payload = await _getJson(
      client,
      uri,
      retries: 1,
      timeout: const Duration(seconds: 12),
    );
    final response = payload['response'];
    if (response is! Map) return const [];
    final docs = response['docs'];
    if (docs is! List) return const [];
    final parsed = <_ItemDoc>[];
    for (final raw in docs) {
      if (raw is! Map) continue;
      final doc = _docFrom(raw.cast<String, dynamic>());
      if (doc != null) parsed.add(doc);
    }
    return parsed;
  }

  Future<ArchiveEntry?> _fetchEntry(
    http.Client client,
    String identifier,
  ) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/metadata/${Uri.encodeComponent(identifier)}',
      );
      final payload = await _getJson(
        client,
        uri,
        retries: 0,
        timeout: const Duration(seconds: 10),
      );
      return parseArchiveItem(
        identifier: identifier,
        payload: payload,
        baseUrl: baseUrl,
      );
    } on Object catch (error) {
      Logger.debug('Could not read Internet Archive item $identifier: $error');
      return null;
    }
  }

  Future<Map<String, dynamic>> _getJson(
    http.Client client,
    Uri uri, {
    required int retries,
    required Duration timeout,
  }) async {
    Exception? lastError;
    for (var attempt = 0; attempt <= retries; attempt++) {
      try {
        final response = await client
            .get(
              uri,
              headers: const {
                'Accept': 'application/json',
                'User-Agent': _userAgent,
              },
            )
            .timeout(timeout);
        if (response.statusCode != 200) {
          throw _ArchiveStatusException(response.statusCode);
        }
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException(
            'The catalog returned an unexpected payload',
          );
        }
        return decoded;
      } on TimeoutException catch (error) {
        lastError = error;
      } on http.ClientException catch (error) {
        lastError = error;
      } on _ArchiveStatusException catch (error) {
        if (error.statusCode < 500) rethrow;
        lastError = error;
      }
      if (attempt < retries) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
    throw lastError ?? const FormatException('The catalog request failed');
  }

  _ItemDoc? _docFrom(Map<String, dynamic> raw) {
    final identifier = '${raw['identifier'] ?? ''}'.trim();
    if (identifier.isEmpty) return null;
    DownloadAudioFormat? bestFormat;
    for (final label in _textList(raw['format'])) {
      final format = archiveAudioFormat(label, '');
      if (format == null) continue;
      if (bestFormat == null || format.index < bestFormat.index) {
        bestFormat = format;
      }
    }
    return _ItemDoc(
      identifier: identifier,
      title: _text(raw['title']) ?? '',
      creator: _text(raw['creator']) ?? '',
      downloads: _intValue(raw['downloads']) ?? 0,
      bestFormat: bestFormat,
    );
  }

  List<_Candidate> _rank({
    required List<_ItemDoc> docs,
    required List<_ResolvedDoc> resolved,
    required List<String> tokens,
  }) {
    final byId = <String, _Candidate>{};
    void put(_ItemDoc doc, double bonus) {
      final score = _score(doc, tokens) + bonus;
      final existing = byId[doc.identifier];
      if (existing == null || score > existing.score) {
        byId[doc.identifier] = _Candidate(
          identifier: doc.identifier,
          score: score,
          downloads: doc.downloads,
          formatRank: _formatRank(doc),
        );
      }
    }

    final significant = _significantTokens(tokens);
    final matchTokens = significant.isEmpty ? tokens : significant;
    final minimumCoverage = matchTokens.length == 1 ? 1 : 2;
    for (final doc in docs) {
      if (_coverage(doc, matchTokens) >= minimumCoverage) put(doc, 0);
    }
    for (final entry in resolved) {
      put(entry.doc, entry.weight);
    }
    return byId.values.toList()..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byFormat = a.formatRank.compareTo(b.formatRank);
      if (byFormat != 0) return byFormat;
      return b.downloads.compareTo(a.downloads);
    });
  }

  bool _preferAlbum(DownloadAlbum candidate, DownloadAlbum current) {
    final candidateRank = _albumFormatRank(candidate);
    final currentRank = _albumFormatRank(current);
    if (candidateRank != currentRank) return candidateRank < currentRank;
    if (candidate.trackCount != current.trackCount) {
      return candidate.trackCount > current.trackCount;
    }
    return (candidate.totalSizeBytes ?? 0) > (current.totalSizeBytes ?? 0);
  }

  bool _preferTrack(DownloadTrack candidate, DownloadTrack current) {
    if (candidate.format.index != current.format.index) {
      return candidate.format.index < current.format.index;
    }
    return (candidate.sizeBytes ?? 0) > (current.sizeBytes ?? 0);
  }

  int _albumFormatRank(DownloadAlbum album) {
    return album.bestFormat?.index ?? DownloadAudioFormat.values.length;
  }

  double _score(_ItemDoc doc, List<String> tokens) {
    final significant = _significantTokens(tokens);
    final matchTokens = significant.isEmpty ? tokens : significant;
    final coverage = _coverage(doc, matchTokens) / matchTokens.length;
    final phrase = doc.haystack.contains(tokens.join(' ')) ? 0.5 : 0.0;
    final exactTitle = _foldText(doc.title).trim() == tokens.join(' ')
        ? 1.0
        : 0.0;
    return coverage + phrase + exactTitle;
  }

  int _formatRank(_ItemDoc doc) {
    return doc.bestFormat?.index ?? DownloadAudioFormat.values.length;
  }

  int _coverage(_ItemDoc doc, List<String> tokens) {
    return tokens.where(doc.haystack.contains).length;
  }

  bool _matchesTrack(DownloadTrack track, List<String> queryTokens) {
    final titleTokens = _foldTokens(track.title).toSet();
    final significant = queryTokens
        .where((token) => !_stopwords.contains(token))
        .toList(growable: false);
    final required = significant.isEmpty ? queryTokens : significant;
    final titleHit =
        required.any(titleTokens.contains) ||
        _foldText(track.title).contains(queryTokens.join(' '));
    if (!titleHit) return false;
    final combined = <String>{
      ...titleTokens,
      ..._foldTokens(track.artist ?? ''),
      ..._foldTokens(track.album ?? ''),
      ..._foldTokens(track.albumArtist ?? ''),
    };
    return required.every(combined.contains);
  }

  List<String> _significantTokens(List<String> tokens) {
    return [
      for (final token in tokens)
        if (token.length > 1 && !_stopwords.contains(token)) token,
    ];
  }

  bool _isCompilationArtist(String artist) {
    final lower = artist.trim().toLowerCase();
    return lower.isEmpty || _compilationArtists.contains(lower);
  }

  List<String> _artistVariants(String artist) {
    final trimmed = artist.trim();
    if (trimmed.isEmpty) return const [];
    final parts = trimmed.split(
      RegExp(
        r'\s+(?:feat\.?|ft\.?|with|and|&|x|×)\s+|,\s*',
        caseSensitive: false,
      ),
    );
    final variants = <String>[];
    for (final part in [trimmed, ...parts]) {
      final candidate = part.trim();
      if (candidate.isEmpty) continue;
      final lower = candidate.toLowerCase();
      if (variants.any((existing) => existing.toLowerCase() == lower)) continue;
      variants.add(candidate);
    }
    return variants.take(3).toList(growable: false);
  }

  double _titleSimilarity(_ItemDoc doc, List<String> albumTokens) {
    if (albumTokens.isEmpty) return 0;
    final titleTokens = _foldTokens(doc.title);
    var matched = 0;
    for (final target in albumTokens) {
      if (titleTokens.any((token) => _tokenMatches(token, target))) {
        matched++;
      }
    }
    return matched / albumTokens.length;
  }

  bool _tokenMatches(String a, String b) {
    if (a == b) return true;
    if (a.length < 4 || b.length < 4) return false;
    return a.substring(0, 4) == b.substring(0, 4);
  }

  String _cleanAlbumQuery(String title) {
    return title
        .replaceAll(RegExp(r'[\(\[].*?[\)\]]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _dedupeKey(List<String?> parts) {
    return parts
        .whereType<String>()
        .map((part) => _foldTokens(part).join(' '))
        .where((part) => part.isNotEmpty)
        .join('|');
  }

  List<String> _rawTokens(String value) {
    return value
        .toLowerCase()
        .split(_separator)
        .where((token) => token.isNotEmpty)
        .toList(growable: false);
  }

  List<String> _foldTokens(String value) => _rawTokens(_foldText(value));

  String _escape(String phrase) {
    return phrase
        .replaceAll(':', ' ')
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAll(RegExp(r'[\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String? _text(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is List) {
      final parts = [
        for (final item in value)
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ];
      return parts.isEmpty ? null : parts.join(', ');
    }
    return null;
  }

  int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  List<String> _textList(Object? value) {
    if (value is String) return [value];
    if (value is List) {
      return [
        for (final item in value)
          if (item is String) item,
      ];
    }
    return const [];
  }
}

String _foldText(String value) {
  final lower = value.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_diacritics[char] ?? char);
  }
  return buffer.toString();
}

final RegExp _separator = RegExp(r'[\s,.;:!?()\[\]{}"\/\\|&+\-–—]+');

const Set<String> _compilationArtists = {
  'various artists',
  'various',
  'v.a.',
  'va',
  'unknown',
  'unknown artist',
};

const Set<String> _stopwords = {
  'the',
  'a',
  'an',
  'of',
  'and',
  'or',
  'in',
  'on',
  'at',
  'to',
  'for',
  'de',
  'del',
  'la',
  'el',
  'los',
  'las',
  'un',
  'una',
  'unos',
  'unas',
  'y',
  'o',
  'en',
  'al',
  'que',
  'mi',
  'tu',
  'su',
  'lo',
};

const Map<String, String> _diacritics = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ñ': 'n',
  'ç': 'c',
  'ý': 'y',
  'ÿ': 'y',
  'ß': 'ss',
};

final class _ItemDoc {
  new({
    required this.identifier,
    required this.title,
    required this.creator,
    required this.downloads,
    required this.bestFormat,
  });

  final String identifier;
  final String title;
  final String creator;
  final int downloads;
  final DownloadAudioFormat? bestFormat;

  String get haystack => _foldText('$title $creator');
}

final class _Candidate {
  const new({
    required this.identifier,
    required this.score,
    required this.downloads,
    required this.formatRank,
  });

  final String identifier;
  final double score;
  final int downloads;
  final int formatRank;
}

final class _ResolvedDoc {
  const new(this.doc, this.weight);

  final _ItemDoc doc;
  final double weight;
}

final class _ArchiveStatusException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Internet Archive responded HTTP $statusCode';
}
