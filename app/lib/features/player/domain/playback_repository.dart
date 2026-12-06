import 'package:alloy/core/result.dart';
import 'package:alloy/features/player/domain/playback_session.dart';

/// Storage for [PlaybackSession].
///
/// Implementations read the persisted session once during startup and then
/// keep [current] in memory, so the player can restore it synchronously.
abstract interface class PlaybackRepository {
  /// Latest session; defaults until [load] completes.
  PlaybackSession get current;

  /// Loads the persisted session into [current].
  Future<void> load();

  /// Persists [session] and makes it the new [current].
  Future<Result<void>> save(PlaybackSession session);

  /// Updates only the saved position, keeping the rest of the session.
  ///
  /// It is much cheaper than [save] when the queue is large, so the player
  /// uses it for the periodic position checkpoint.
  Future<Result<void>> savePosition(int positionMs);
}

/// [PlaybackRepository] that keeps the session in memory.
///
/// It is the fallback when a host does not provide persistence, which keeps
/// widgets and tests working without a database.
final class InMemoryPlaybackRepository implements PlaybackRepository {
  /// Creates the repository, starting from [initial].
  new({PlaybackSession initial = const PlaybackSession()}) : _current = initial;

  PlaybackSession _current;

  @override
  PlaybackSession get current => _current;

  @override
  Future<void> load() async {}

  @override
  Future<Result<void>> save(PlaybackSession session) async {
    _current = session;
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> savePosition(int positionMs) async {
    _current = _current.copyWith(positionMs: positionMs);
    return const Ok<void>(null);
  }
}
