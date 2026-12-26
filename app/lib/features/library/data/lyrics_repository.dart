import 'dart:async';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:alloy/features/library/domain/lyrics_parser.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:drift/drift.dart';

/// Resolves the lyrics of a track in a fixed order.
///
/// 1. The lyrics stored in the metadata (`tracks.lyrics`), read locally.
/// 2. The online [sources], one at a time and only when the listener allows it
///    and the stored lyrics still have no timing: synced lyrics always win.
///
/// A hit from an online source is written back to the database, so the next
/// open of the same track never needs the network again.
final class LyricsRepository implements LyricsProvider {
  /// Creates the repository.
  ///
  /// [sourceDelay] sits between online requests (LRCLIB asks for 200-500 ms);
  /// sources are always awaited one at a time, never in parallel.
  new({
    required this.local,
    required this.sources,
    required this.database,
    this.sourceDelay = const Duration(milliseconds: 300),
  });

  /// Provider that reads the lyrics stored during the scan.
  final LyricsProvider local;

  /// Online fallbacks, tried in order.
  final List<LyricsSource> sources;

  /// Library database where online hits are persisted.
  final AppDatabase database;

  /// Pause between two online sources.
  final Duration sourceDelay;

  /// Requests already running, so opening the same track twice does not send
  /// two identical requests.
  final _inFlight = <String, Future<Result<Lyrics?>>>{};

  @override
  Future<Result<Lyrics?>> lyricsFor(Track track, {bool searchOnline = true}) {
    final key = '${track.id}|$searchOnline';
    final running = _inFlight[key];
    if (running != null) return running;
    final request = _resolve(track, searchOnline: searchOnline);
    _inFlight[key] = request;
    return request.whenComplete(() => _inFlight.remove(key));
  }

  Future<Result<Lyrics?>> _resolve(
    Track track, {
    required bool searchOnline,
  }) async {
    final stored = await local.lyricsFor(track);
    final storedLyrics = stored.valueOrNull;
    if (storedLyrics != null && storedLyrics.hasSynced) return stored;

    // Without permission to search online, the stored result is all there is.
    if (!searchOnline) return _emptyWhenMissing(stored);

    for (var index = 0; index < sources.length; index++) {
      if (index > 0) await Future<void>.delayed(sourceDelay);
      final result = await sources[index].fetch(track);
      final failure = result.failureOrNull;
      if (failure != null) {
        Logger.warning(
          'Lyrics source ${sources[index].runtimeType} failed: '
          '${failure.message}',
        );
        continue;
      }
      final lyrics = result.valueOrNull;
      if (lyrics == null || lyrics.isEmpty) continue;
      // Untimed lyrics already stored are not replaced by untimed online ones.
      if (!lyrics.hasSynced && storedLyrics != null && storedLyrics.hasPlain) {
        continue;
      }
      await _store(track, lyrics);
      return Ok<Lyrics?>(lyrics);
    }

    // No source had timing: the lyrics stored in the metadata still show.
    if (storedLyrics != null && !storedLyrics.isEmpty) {
      return Ok<Lyrics?>(storedLyrics);
    }
    return const Ok<Lyrics?>(null);
  }

  /// Turns "track not in the database" into "no lyrics".
  ///
  /// The empty state is the right screen there; only real read errors surface.
  Result<Lyrics?> _emptyWhenMissing(Result<Lyrics?> result) {
    return switch (result) {
      Ok() => const Ok<Lyrics?>(null),
      Err(:final failure) when failure is NotFoundFailure => const Ok<Lyrics?>(
        null,
      ),
      Err() => result,
    };
  }

  /// Persists [lyrics] in the same column the scan fills.
  Future<void> _store(Track track, Lyrics lyrics) async {
    try {
      await (database.update(database.tracks)
            ..where((row) => row.id.equals(track.id)))
          .write(TracksCompanion(lyrics: Value(encodeLyrics(lyrics))));
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not store the lyrics of ${track.id}',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
