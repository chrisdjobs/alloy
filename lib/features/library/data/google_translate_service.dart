import 'dart:async';
import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/translation_service.dart';
import 'package:http/http.dart' as http;

/// Translation through the unofficial Google Translate endpoint.
///
/// The endpoint needs no API key and takes the text as `q`; the response is a
/// nested JSON array whose first element holds `[translation, source]` pairs.
///
/// Requests are kept under control because the endpoint is unofficial: one at a
/// time, a pause between two requests, at most [maxPerWindow] per [window], no
/// retries, and a [cooldown] after a 429 or [failureThreshold] consecutive
/// failures. Identical requests already in flight are shared.
final class GoogleTranslateService implements TranslationService {
  /// Creates the service.
  new({
    this.client,
    this.baseUrl,
    this.requestGap = const Duration(seconds: 1),
    this.window = const Duration(minutes: 1),
    this.maxPerWindow = 10,
    this.cooldown = const Duration(minutes: 10),
    this.failureThreshold = 3,
    this.requestTimeout = const Duration(seconds: 10),
    DateTime Function()? clock,
    Future<void> Function(Duration)? sleep,
  }) : _clock = clock ?? DateTime.now,
       _sleep = sleep ?? _defaultSleep;

  /// HTTP client to use; a fresh one is opened per request when null.
  final http.Client? client;

  /// Overrides the Google Translate base URL.
  final String? baseUrl;

  /// Shortest pause between two requests.
  final Duration requestGap;

  /// Length of the rate-limit window.
  final Duration window;

  /// Requests allowed inside [window].
  final int maxPerWindow;

  /// Pause after a 429 or repeated failures.
  final Duration cooldown;

  /// Consecutive failures that trigger [cooldown].
  final int failureThreshold;

  /// Timeout of a single request.
  final Duration requestTimeout;

  final DateTime Function() _clock;
  final Future<void> Function(Duration) _sleep;

  /// Tail of the serialized request chain, so requests never overlap.
  Future<void> _tail = Future<void>.value();

  /// Requests already running, so the same text is never sent twice.
  final _inFlight = <String, Future<Result<String>>>{};

  /// Start times of the requests inside the current window.
  final _requestTimes = <DateTime>[];

  /// End of the current pause, when one is active.
  DateTime? _cooldownUntil;

  /// Time of the last request that reached the endpoint.
  DateTime? _lastRequestAt;

  /// Failures since the last success, used to trip [cooldown].
  var _consecutiveFailures = 0;

  @override
  Future<Result<List<String?>>> translateLines({
    required String trackId,
    required List<String> lines,
    required String targetLanguage,
  }) async {
    if (lines.isEmpty) return const Ok(<String?>[]);
    final language = targetLanguage.trim();
    if (language.isEmpty) return const Ok(<String?>[]);
    // Nothing to translate: an all-blank page is not worth a request.
    if (lines.every((line) => line.trim().isEmpty)) {
      return Ok(List<String?>.filled(lines.length, ''));
    }

    final batch = await _request(lines.join('\n'), language);
    final batchFailure = batch.failureOrNull;
    if (batchFailure != null) return Err(batchFailure);

    final parts = (batch.valueOrNull ?? '').split('\n');
    if (parts.length == lines.length) {
      return Ok(<String?>[for (final part in parts) part.trim()]);
    }

    // The endpoint merged or split the lines: translate them one by one. A
    // failure here stops the run instead of retrying, so a 429 does not turn
    // into a burst of requests.
    final results = List<String?>.filled(lines.length, null);
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      if (line.trim().isEmpty) {
        results[index] = '';
        continue;
      }
      final single = await _request(line, language);
      final translated = single.valueOrNull;
      if (translated == null) break;
      results[index] = translated.trim();
    }
    return Ok(results);
  }

  /// Translates [text] once, sharing the request with an identical one.
  Future<Result<String>> _request(String text, String language) {
    final key = '$language\u0000$text';
    final running = _inFlight[key];
    if (running != null) return running;

    final request = _enqueue(() => _send(text, language));
    // A block body keeps the callback from returning the shared future itself,
    // which would make `whenComplete` wait on it forever.
    final shared = request.whenComplete(() {
      _inFlight.remove(key)?.ignore();
    });
    _inFlight[key] = shared;
    return shared;
  }

  /// Queues [action] behind the previous one, keeping requests serial.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    return previous.then((_) async {
      try {
        return await action();
      } finally {
        done.complete();
      }
    });
  }

  /// Sends one request, honoring the rate limits and the cooldown.
  Future<Result<String>> _send(String text, String language) async {
    final pausedUntil = _cooldownUntil;
    if (pausedUntil != null && _clock().isBefore(pausedUntil)) {
      return const Err(
        Failure.io(message: 'Translation is paused after a failure'),
      );
    }

    await _waitForSlot();

    final client = this.client ?? http.Client();
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl/translate_a/single'),
            headers: {'Accept': 'application/json', 'User-Agent': _userAgent},
            body: {
              'client': 'gtx',
              'sl': 'auto',
              'tl': language,
              'dt': 't',
              'q': text,
            },
          )
          .timeout(requestTimeout);

      if (response.statusCode == 429) {
        _enterCooldown();
        return const Err(
          Failure.io(message: 'Google Translate rate limited the request'),
        );
      }
      if (response.statusCode != 200) {
        _registerFailure();
        return Err(
          Failure.io(
            message: 'Google Translate responded ${response.statusCode}',
          ),
        );
      }

      final translated = _parse(response.bodyBytes);
      if (translated == null) {
        _registerFailure();
        return const Err(
          Failure.parse(
            message: 'Google Translate returned an unexpected payload',
          ),
        );
      }
      _consecutiveFailures = 0;
      return Ok(translated);
    } on Exception catch (error, stackTrace) {
      _registerFailure();
      return Err(
        Failure.io(
          message: 'Could not reach Google Translate',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      if (this.client == null) client.close();
    }
  }

  /// Waits until a request is allowed by the gap and the window.
  Future<void> _waitForSlot() async {
    final now = _clock();
    var wait = Duration.zero;

    final last = _lastRequestAt;
    if (last != null) {
      final since = now.difference(last);
      if (since < requestGap) wait = requestGap - since;
    }

    _requestTimes.removeWhere((time) => now.difference(time) >= window);
    if (_requestTimes.length >= maxPerWindow) {
      final untilFree = window - now.difference(_requestTimes.first);
      if (untilFree > wait) wait = untilFree;
    }

    if (wait > Duration.zero) await _sleep(wait);
    _lastRequestAt = _clock();
    _requestTimes.add(_lastRequestAt!);
  }

  void _enterCooldown() {
    _cooldownUntil = _clock().add(cooldown);
    _consecutiveFailures = 0;
    Logger.warning('Google Translate paused for $cooldown after a failure');
  }

  void _registerFailure() {
    _consecutiveFailures++;
    if (_consecutiveFailures >= failureThreshold) _enterCooldown();
  }

  /// Joins the translated sentences of a payload; null when it is malformed.
  String? _parse(List<int> bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! List || decoded.isEmpty) return null;
    final sentences = decoded.first;
    if (sentences is! List) return null;

    final buffer = StringBuffer();
    for (final sentence in sentences) {
      if (sentence is! List || sentence.isEmpty) continue;
      final translation = sentence.first;
      if (translation is String) buffer.write(translation);
    }
    final result = buffer.toString();
    return result.isEmpty ? null : result;
  }

  String get _baseUrl => baseUrl ?? 'https://translate.googleapis.com';

  String get _userAgent =>
      'Mozilla/5.0 (compatible; Alloy/0.1; +https://github.com/dynamjobs/alloy)';

  static Future<void> _defaultSleep(Duration duration) =>
      Future<void>.delayed(duration);
}
