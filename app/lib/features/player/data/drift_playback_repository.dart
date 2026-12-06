import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/player/data/database/playback_database.dart';
import 'package:alloy/features/player/data/playback_session_codec.dart';
import 'package:alloy/features/player/domain/playback_repository.dart';
import 'package:alloy/features/player/domain/playback_session.dart';

/// [PlaybackRepository] backed by the playback database.
final class DriftPlaybackRepository implements PlaybackRepository {
  /// Creates the repository around [database].
  new({required this.database});

  /// Database that stores the key/value rows.
  final PlaybackDatabase database;

  PlaybackSession _current = const PlaybackSession();

  @override
  PlaybackSession get current => _current;

  @override
  Future<void> load() async {
    final rows = await database.select(database.playbackEntries).get();
    _current = PlaybackSessionCodec.decode({
      for (final row in rows) row.entryKey: row.value,
    });
  }

  @override
  Future<Result<void>> save(PlaybackSession session) async {
    try {
      final entries = PlaybackSessionCodec.encode(session);
      await database.batch((batch) {
        // Replacing the rows keeps cleared values from lingering as stale keys.
        batch
          ..deleteAll(database.playbackEntries)
          ..insertAll(database.playbackEntries, [
            for (final entry in entries.entries)
              PlaybackEntriesCompanion.insert(
                entryKey: entry.key,
                value: entry.value,
              ),
          ]);
      });
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the playback session',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
    _current = session;
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> savePosition(int positionMs) async {
    try {
      await database
          .into(database.playbackEntries)
          .insertOnConflictUpdate(
            PlaybackEntriesCompanion.insert(
              entryKey: PlaybackSessionCodec.positionMsKey,
              value: '$positionMs',
            ),
          );
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the playback position',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
    _current = _current.copyWith(positionMs: positionMs);
    return const Ok<void>(null);
  }
}
