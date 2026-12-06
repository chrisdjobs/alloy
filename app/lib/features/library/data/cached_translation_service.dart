import 'dart:convert';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:alloy/features/library/domain/translation_service.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Variable;

/// [TranslationService] that stores each translation in the library database.
///
/// The cache key is the track, the target language and a hash of the source
/// lyrics, so a rescan or an edited lyrics tag invalidates it on its own and
/// the same song is only sent to the network once.
final class CachedTranslationService implements TranslationService {
  /// Creates the service around the network [service] and the library cache.
  new({required this.service, required this.database});

  /// Network translator used on a cache miss.
  final TranslationService service;

  /// Library database that keeps the translations.
  final AppDatabase database;

  @override
  Future<Result<List<String?>>> translateLines({
    required String trackId,
    required List<String> lines,
    required String targetLanguage,
  }) async {
    if (lines.isEmpty) return const Ok(<String?>[]);
    final language = targetLanguage.trim();
    if (language.isEmpty) return const Ok(<String?>[]);

    final hash = sha256.convert(utf8.encode(lines.join('\n'))).toString();
    final cached = await _read(trackId, language, hash, lines.length);
    if (cached != null) return Ok(cached);

    final result = await service.translateLines(
      trackId: trackId,
      lines: lines,
      targetLanguage: language,
    );
    final translated = result.valueOrNull;
    // A failed request is not cached, so the retry can reach the network.
    if (translated == null || translated.length != lines.length) return result;

    await _store(trackId, language, hash, translated);
    return result;
  }

  /// Cached lines, or null when there is no usable row for this hash.
  Future<List<String?>?> _read(
    String trackId,
    String language,
    String hash,
    int lineCount,
  ) async {
    try {
      final rows = await database
          .customSelect(
            'SELECT translation, line_count FROM lyrics_translations '
            'WHERE track_id = ? AND language = ? AND lyrics_hash = ? '
            'LIMIT 1',
            variables: [
              Variable.withString(trackId),
              Variable.withString(language),
              Variable.withString(hash),
            ],
          )
          .get();
      if (rows.isEmpty) return null;

      final row = rows.first;
      if (row.read<int>('line_count') != lineCount) return null;
      final parts = row.read<String>('translation').split('\n');
      return parts.length == lineCount ? parts : null;
    } on Exception catch (error) {
      Logger.warning('Could not read a cached translation: $error');
      return null;
    }
  }

  /// Persists [lines] for this track, language and hash.
  Future<void> _store(
    String trackId,
    String language,
    String hash,
    List<String?> lines,
  ) async {
    final translation = lines.map((line) => line ?? '').join('\n');
    try {
      await database.customStatement(
        'INSERT OR REPLACE INTO lyrics_translations '
        '(track_id, language, lyrics_hash, translation, line_count) '
        'VALUES (?, ?, ?, ?, ?)',
        [trackId, language, hash, translation, lines.length],
      );
    } on Exception catch (error) {
      Logger.warning('Could not store a translation: $error');
    }
  }
}
