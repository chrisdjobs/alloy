import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/lyrics_parser.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Online lyrics from [LRCLIB](https://lrclib.net), the first fallback source.
///
/// LRCLIB needs no API key; it asks clients to identify themselves with a
/// `User-Agent`. A registered client-side application can additionally send its
/// public `Lrclib-App-Id`, configured in `.env`, to receive a higher rate
/// limit.
final class LrclibLyricsSource implements LyricsSource {
  /// Creates the source.
  ///
  /// [client] is closed by the caller when given; without it each request opens
  /// and closes its own client.
  const new({this.client, this.baseUrl, this.userAgent, this.appId});

  /// HTTP client to use; a fresh one is opened for every request when null.
  final http.Client? client;

  /// Overrides `LRCLIB_BASE_URL` from the environment.
  final String? baseUrl;

  /// Overrides `LRCLIB_USER_AGENT` from the environment.
  final String? userAgent;

  /// Overrides `LRCLIB_APP_ID` from the environment.
  final String? appId;

  @override
  Future<Result<Lyrics?>> fetch(Track track) async {
    final artist = track.artist?.trim();
    if (artist == null || artist.isEmpty) {
      // LRCLIB requires the artist to match a record.
      return const Ok<Lyrics?>(null);
    }

    final uri = Uri.parse('$_baseUrl/api/get').replace(
      queryParameters: {
        'track_name': track.title,
        'artist_name': artist,
        if (track.album != null && track.album!.trim().isNotEmpty)
          'album_name': track.album!.trim(),
        if (_durationSeconds(track) case final duration?)
          'duration': '$duration',
      },
    );

    final registeredAppId = _registeredAppId;
    final client = this.client ?? http.Client();
    try {
      final response = await client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'User-Agent': _userAgent,
              'Lrclib-App-Id': ?registeredAppId,
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 404) return const Ok<Lyrics?>(null);
      if (response.statusCode != 200) {
        return Err(Failure.io(message: _errorMessage(response)));
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        return const Err(
          Failure.parse(message: 'LRCLIB returned an unexpected payload'),
        );
      }
      return Ok<Lyrics?>(_lyricsOf(decoded));
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not fetch lyrics from LRCLIB',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (this.client == null) client.close();
    }
  }

  /// Lyrics of a record; `null` for instrumentals or empty records.
  Lyrics? _lyricsOf(Map<String, dynamic> record) {
    if (record['instrumental'] == true) return null;
    final synced = record['syncedLyrics'];
    if (synced is String && synced.trim().isNotEmpty) {
      final parsed = parseLyrics(synced);
      if (!parsed.isEmpty) return parsed;
    }
    final plain = record['plainLyrics'];
    if (plain is String && plain.trim().isNotEmpty) {
      return Lyrics(plain: plain.trim());
    }
    return null;
  }

  /// Duration in whole seconds, only when LRCLIB would accept it.
  int? _durationSeconds(Track track) {
    final milliseconds = track.durationMs;
    if (milliseconds == null) return null;
    final seconds = (milliseconds / 1000).round();
    return seconds >= 1 && seconds <= 3600 ? seconds : null;
  }

  /// Human readable detail, honoring the `Retry-After` hint when present.
  String _errorMessage(http.Response response) {
    final retryAfter = response.headers['retry-after'];
    final suffix = retryAfter == null ? '' : ' (retry after $retryAfter s)';
    return 'LRCLIB responded ${response.statusCode}$suffix';
  }

  String get _baseUrl =>
      baseUrl ?? dotenv.env['LRCLIB_BASE_URL'] ?? 'https://lrclib.net';

  String get _userAgent =>
      userAgent ??
      dotenv.env['LRCLIB_USER_AGENT'] ??
      'Alloy (https://github.com/dynamjobs/alloy)';

  /// Public app id of the registered client-side application, when configured.
  String? get _registeredAppId {
    final value = appId ?? dotenv.env['LRCLIB_APP_ID'];
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
