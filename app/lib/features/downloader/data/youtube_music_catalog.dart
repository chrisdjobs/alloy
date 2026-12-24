import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_catalog.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:http/http.dart' as http;

/// Searches YouTube Music's public catalog for songs.
///
/// The InnerTube search endpoint returns title, artists, album, duration and
/// cover art for each song without an API key. Tracks are offered as M4A: the
/// downloader fetches the native AAC stream with yt-dlp on device, so nothing
/// is transcoded and the file keeps its M4A container.
final class YoutubeMusicCatalog implements DownloadCatalog {
  /// Creates the catalog.
  const new({this.client, this.baseUrl = 'https://music.youtube.com'});

  /// HTTP client to use; a fresh one is opened for every search when null.
  final http.Client? client;

  /// Overrides the YouTube Music host, mainly for tests.
  final String baseUrl;

  /// Songs-only search filter used by the YouTube Music web client.
  static const _songsFilter = 'Eg-KAQwIARAAGAAgACgAMABqChAEEAMQCRAFEAo%3D';

  /// Web client of YouTube Music; the name and number select the WEB_REMIX
  /// API shape that returns the song rows.
  static const _clientName = 'WEB_REMIX';
  static const _clientNumber = '67';

  /// Used only if the homepage does not expose the current web client version.
  static const _fallbackClientVersion = '1.20250101.01.00';

  /// The InnerTube endpoint expects a browser user agent.
  static const _userAgent =
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0 Safari/537.36';

  static const _maxTracks = 10;
  static const _timeout = Duration(seconds: 12);

  static final _durationPattern = RegExp(r'^\d+:\d{2}(?::\d{2})?$');
  static final _visitorPattern = RegExp('"VISITOR_DATA":"(.*?)"');
  static final _clientVersionPattern = RegExp(
    '"INNERTUBE_CLIENT_VERSION":"(.*?)"',
  );
  static final _apiKeyPattern = RegExp('"INNERTUBE_API_KEY":"(.*?)"');
  static final _coverSizeSuffix = RegExp(r'=w\d+-h\d+[^/]*$');

  /// CDN replacement that requests a 544 px cover instead of the 60/120 px
  /// thumbnails listed in the search response.
  static const _coverSize = '=w544-h544-l90-rj';

  @override
  Future<Result<DownloadSearchResults>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const Ok(DownloadSearchResults());
    final httpClient = client ?? http.Client();
    try {
      final config = await _fetchConfig(httpClient);
      final clientVersion = config.clientVersion ?? _fallbackClientVersion;
      final uri = Uri.parse('$baseUrl/youtubei/v1/search').replace(
        queryParameters: {'prettyPrint': 'false', 'key': ?config.apiKey},
      );
      final response = await httpClient
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Origin': baseUrl,
              'Referer': '$baseUrl/',
              'User-Agent': _userAgent,
              'X-YouTube-Client-Name': _clientNumber,
              'X-YouTube-Client-Version': clientVersion,
              'X-Goog-Visitor-Id': ?config.visitorData,
            },
            body: jsonEncode({
              'context': {
                'client': {
                  'clientName': _clientName,
                  'clientVersion': clientVersion,
                  'hl': 'en',
                  'gl': 'US',
                  'visitorData': ?config.visitorData,
                },
                'user': {'lockedSafetyMode': false},
              },
              'query': trimmed,
              'params': _songsFilter,
            }),
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw _YoutubeStatusException(response.statusCode);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) return const Ok(DownloadSearchResults());
      final tracks = <DownloadTrack>[];
      _collectTracks(decoded, tracks);
      return Ok(DownloadSearchResults(tracks: List.unmodifiable(tracks)));
    } on Object catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not reach the YouTube Music catalog',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }

  Future<_PageConfig> _fetchConfig(http.Client client) async {
    try {
      final response = await client
          .get(
            Uri.parse('$baseUrl/'),
            headers: const {
              'Accept': 'text/html,application/xhtml+xml',
              'Accept-Language': 'en-US,en;q=0.9',
              'User-Agent': _userAgent,
            },
          )
          .timeout(_timeout);
      if (response.statusCode != 200) return const _PageConfig();
      final html = utf8.decode(response.bodyBytes);
      return _PageConfig(
        visitorData: _firstMatch(html, _visitorPattern),
        clientVersion: _firstMatch(html, _clientVersionPattern),
        apiKey: _firstMatch(html, _apiKeyPattern),
      );
    } on Object {
      // The search still answers with the fallback client version; any real
      // connectivity problem is reported by the search request itself.
      return const _PageConfig();
    }
  }

  void _collectTracks(Object? node, List<DownloadTrack> tracks) {
    if (tracks.length >= _maxTracks) return;
    if (node is Map) {
      final renderer = node['musicResponsiveListItemRenderer'];
      if (renderer is Map) {
        final track = _trackFromRenderer(renderer.cast<String, dynamic>());
        if (track != null) tracks.add(track);
        if (tracks.length >= _maxTracks) return;
      }
      for (final value in node.values) {
        _collectTracks(value, tracks);
        if (tracks.length >= _maxTracks) return;
      }
    } else if (node is List) {
      for (final value in node) {
        _collectTracks(value, tracks);
        if (tracks.length >= _maxTracks) return;
      }
    }
  }

  DownloadTrack? _trackFromRenderer(Map<String, dynamic> renderer) {
    final playlistItem = renderer['playlistItemData'];
    final videoId = playlistItem is Map ? playlistItem['videoId'] : null;
    if (videoId is! String || videoId.isEmpty) return null;
    final columns = renderer['flexColumns'];
    if (columns is! List) return null;

    final title = _textOf(_runs(_columnAt(columns, 0))).trim();
    if (title.isEmpty) return null;

    final artist = StringBuffer();
    var artistDone = false;
    String? album;
    String? durationText;
    for (final run in _runs(_columnAt(columns, 1))) {
      final text = run['text'];
      if (text is! String) continue;
      final trimmed = text.trim();
      if (trimmed.isEmpty) continue;
      if (_durationPattern.hasMatch(trimmed)) {
        durationText ??= trimmed;
        artistDone = true;
        continue;
      }
      final browseId = _browseId(run);
      if (browseId != null && browseId.startsWith('MPREb_')) {
        album ??= trimmed;
        artistDone = true;
        continue;
      }
      if (trimmed == '•') {
        artistDone = true;
        continue;
      }
      if (!artistDone) artist.write(text);
    }

    final artistText = artist.toString().trim();
    return DownloadTrack(
      id: 'youtube_music:$videoId',
      title: title,
      audioUrl: 'https://music.youtube.com/watch?v=$videoId',
      format: DownloadAudioFormat.m4a,
      artist: artistText.isEmpty ? null : artistText,
      album: album,
      durationMs: durationText == null ? null : _durationMs(durationText),
      coverUrl: _coverUrl(renderer),
    );
  }

  List<Map<String, dynamic>> _runs(Map<String, dynamic>? column) {
    if (column == null) return const [];
    final renderer = column['musicResponsiveListItemFlexColumnRenderer'];
    if (renderer is! Map) return const [];
    final text = renderer['text'];
    if (text is! Map) return const [];
    final rawRuns = text['runs'];
    if (rawRuns is! List) {
      final simple = text['simpleText'];
      return simple is String && simple.isNotEmpty
          ? [
              {'text': simple},
            ]
          : const [];
    }
    return [
      for (final run in rawRuns)
        if (run is Map) run.cast<String, dynamic>(),
    ];
  }

  Map<String, dynamic>? _columnAt(List<dynamic> columns, int index) {
    if (index >= columns.length) return null;
    final column = columns[index];
    return column is Map ? column.cast<String, dynamic>() : null;
  }

  String _textOf(List<Map<String, dynamic>> runs) {
    final buffer = StringBuffer();
    for (final run in runs) {
      final text = run['text'];
      if (text is String) buffer.write(text);
    }
    return buffer.toString();
  }

  String? _browseId(Map<String, dynamic> run) {
    final navigation = run['navigationEndpoint'];
    if (navigation is! Map) return null;
    final browse = navigation['browseEndpoint'];
    if (browse is! Map) return null;
    final id = browse['browseId'];
    return id is String ? id : null;
  }

  String? _coverUrl(Map<String, dynamic> renderer) {
    final thumbnail = renderer['thumbnail'];
    if (thumbnail is! Map) return null;
    final musicThumbnail = thumbnail['musicThumbnailRenderer'];
    if (musicThumbnail is! Map) return null;
    final inner = musicThumbnail['thumbnail'];
    if (inner is! Map) return null;
    final thumbnails = inner['thumbnails'];
    if (thumbnails is! List) return null;
    String? largest;
    for (final item in thumbnails) {
      if (item is! Map) continue;
      final url = item['url'];
      if (url is String && url.isNotEmpty) largest = url;
    }
    if (largest == null) return null;
    return largest.replaceFirst(_coverSizeSuffix, _coverSize);
  }

  int? _durationMs(String text) {
    final parts = text.split(':');
    if (parts.length < 2 || parts.length > 3) return null;
    var seconds = 0;
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null) return null;
      seconds = seconds * 60 + value;
    }
    return seconds * 1000;
  }

  String? _firstMatch(String source, RegExp pattern) {
    final value = pattern.firstMatch(source)?.group(1)?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}

final class _PageConfig {
  const new({this.visitorData, this.clientVersion, this.apiKey});

  final String? visitorData;
  final String? clientVersion;
  final String? apiKey;
}

final class _YoutubeStatusException implements Exception {
  const new(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'YouTube Music answered HTTP $statusCode';
}
