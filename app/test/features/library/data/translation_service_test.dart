import 'dart:convert';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/data/cached_translation_service.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:alloy/features/library/data/google_translate_service.dart';
import 'package:alloy/features/library/domain/translation_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('GoogleTranslateService', () {
    test('parses the translated sentences of one batch', () async {
      final client = MockClient((request) async {
        final body = Uri.splitQueryString(request.body);
        expect(body['q'], 'Hello\nBye');
        expect(body['tl'], 'es');
        return _jsonResponse([
          [
            ['Hola\n', 'Hello\n', null, null, 10],
            ['Adiós', 'Bye', null, null, 10],
          ],
          null,
          'en',
        ]);
      });

      final service = GoogleTranslateService(
        client: client,
        clock: _fixedClock(),
        sleep: (_) async {},
      );

      final result = await service.translateLines(
        trackId: 'local:/music/a.mp3',
        lines: ['Hello', 'Bye'],
        targetLanguage: 'es',
      );

      expect(result.valueOrNull, ['Hola', 'Adiós']);
    });

    test('falls back to one request per line when lines are merged', () async {
      final queries = <String>[];
      final client = MockClient((request) async {
        final query = Uri.splitQueryString(request.body)['q']!;
        queries.add(query);
        final translation = query.contains('\n') ? 'Hola Adiós' : 'Hola';
        return _jsonResponse([
          [
            [translation, query, null, null, 10],
          ],
          null,
          'en',
        ]);
      });

      final service = GoogleTranslateService(
        client: client,
        clock: _fixedClock(),
        sleep: (_) async {},
      );

      final result = await service.translateLines(
        trackId: 'local:/music/a.mp3',
        lines: ['Hello', 'Bye'],
        targetLanguage: 'es',
      );

      expect(result.valueOrNull, ['Hola', 'Hola']);
      expect(queries, ['Hello\nBye', 'Hello', 'Bye']);
    });

    test('shares one request between identical lines in flight', () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        return _jsonResponse([
          [
            ['Hola', 'Hello', null, null, 10],
          ],
          null,
          'en',
        ]);
      });

      final service = GoogleTranslateService(
        client: client,
        clock: _fixedClock(),
        sleep: (_) async {},
      );

      final results = await Future.wait([
        service.translateLines(
          trackId: 'a',
          lines: const ['Hello'],
          targetLanguage: 'es',
        ),
        service.translateLines(
          trackId: 'b',
          lines: const ['Hello'],
          targetLanguage: 'es',
        ),
      ]);

      expect(requests, 1);
      expect(results.map((result) => result.valueOrNull), [
        ['Hola'],
        ['Hola'],
      ]);
    });

    test('keeps a gap between requests and caps them per window', () async {
      var now = DateTime(2026);
      final slept = <Duration>[];
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        final query = Uri.splitQueryString(request.body)['q']!;
        return _jsonResponse([
          [
            ['$query!', query, null, null, 10],
          ],
          null,
          'en',
        ]);
      });

      final service = GoogleTranslateService(
        client: client,
        clock: () => now,
        sleep: (duration) async {
          slept.add(duration);
          now = now.add(duration);
        },
        window: const Duration(seconds: 10),
        maxPerWindow: 3,
      );

      for (var index = 0; index < 4; index++) {
        final result = await service.translateLines(
          trackId: 'track-$index',
          lines: ['line $index'],
          targetLanguage: 'es',
        );
        expect(result.valueOrNull, ['line $index!']);
      }

      expect(requests, 4);
      expect(slept, const [
        Duration(seconds: 1),
        Duration(seconds: 1),
        Duration(seconds: 8),
      ]);
    });

    test('pauses after a 429 and resumes when the cooldown ends', () async {
      var now = DateTime(2026);
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        return http.Response('rate limited', 429);
      });

      final service = GoogleTranslateService(
        client: client,
        clock: () => now,
        sleep: (duration) async => now = now.add(duration),
      );

      final limited = await service.translateLines(
        trackId: 'a',
        lines: const ['Hello'],
        targetLanguage: 'es',
      );
      final paused = await service.translateLines(
        trackId: 'a',
        lines: const ['Bye'],
        targetLanguage: 'es',
      );

      expect(limited.failureOrNull, isNotNull);
      expect(paused.failureOrNull, isNotNull);
      expect(requests, 1);

      now = now.add(const Duration(minutes: 11));
      final resumed = await service.translateLines(
        trackId: 'a',
        lines: const ['Again'],
        targetLanguage: 'es',
      );

      expect(resumed.failureOrNull, isNotNull);
      expect(requests, 2);
    });
  });

  group('CachedTranslationService', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase.withExecutor(NativeDatabase.memory());
    });

    tearDown(() => database.close());

    test('serves a stored translation without calling the network', () async {
      final network = _RecordingService(
        (lines) async => Ok([for (final line in lines) 'es:$line']),
      );
      final first = CachedTranslationService(
        service: network,
        database: database,
      );

      final fresh = await first.translateLines(
        trackId: 'local:/music/a.mp3',
        lines: const ['Hello', 'Bye'],
        targetLanguage: 'es',
      );
      expect(fresh.valueOrNull, ['es:Hello', 'es:Bye']);
      expect(network.requests, hasLength(1));

      // A new instance proves the cache lives in the database, not in memory.
      final second = CachedTranslationService(
        service: _RecordingService(
          (_) async => const Err(Failure.io(message: 'must not be called')),
        ),
        database: database,
      );
      final cached = await second.translateLines(
        trackId: 'local:/music/a.mp3',
        lines: const ['Hello', 'Bye'],
        targetLanguage: 'es',
      );

      expect(cached.valueOrNull, ['es:Hello', 'es:Bye']);
      expect(network.requests, hasLength(1));
    });

    test('translates again when the lyrics or language change', () async {
      final network = _RecordingService(
        (lines) async => Ok([for (final line in lines) 'es:$line']),
      );
      final service = CachedTranslationService(
        service: network,
        database: database,
      );

      await service.translateLines(
        trackId: 'a',
        lines: const ['Hello'],
        targetLanguage: 'es',
      );
      await service.translateLines(
        trackId: 'a',
        lines: const ['Hello there'],
        targetLanguage: 'es',
      );
      await service.translateLines(
        trackId: 'a',
        lines: const ['Hello'],
        targetLanguage: 'fr',
      );

      expect(network.requests, hasLength(3));
    });

    test('does not cache a failed translation', () async {
      var calls = 0;
      final network = _RecordingService((lines) async {
        calls++;
        if (calls == 1) return const Err(Failure.io(message: 'offline'));
        return Ok([for (final line in lines) 'es:$line']);
      });
      final service = CachedTranslationService(
        service: network,
        database: database,
      );

      final failed = await service.translateLines(
        trackId: 'a',
        lines: const ['Hello'],
        targetLanguage: 'es',
      );
      expect(failed.failureOrNull, isNotNull);

      final retried = await service.translateLines(
        trackId: 'a',
        lines: const ['Hello'],
        targetLanguage: 'es',
      );

      expect(retried.valueOrNull, ['es:Hello']);
      expect(network.requests, hasLength(2));
    });
  });
}

DateTime Function() _fixedClock() {
  final now = DateTime(2026);
  return () => now;
}

/// JSON response with an explicit UTF-8 charset, as the endpoint sends it.
http.Response _jsonResponse(Object payload) => http.Response(
  jsonEncode(payload),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

final class _RecordingService implements TranslationService {
  new(this.translate);

  final Future<Result<List<String?>>> Function(List<String> lines) translate;
  final requests = <List<String>>[];

  @override
  Future<Result<List<String?>>> translateLines({
    required String trackId,
    required List<String> lines,
    required String targetLanguage,
  }) {
    requests.add(List.of(lines));
    return translate(lines);
  }
}
