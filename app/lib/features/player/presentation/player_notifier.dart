import 'dart:async';
import 'dart:math';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/opened_track.dart';
import 'package:alloy/features/library/domain/play_recorder.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_repository.dart';
import 'package:alloy/features/player/domain/playback_restore.dart';
import 'package:alloy/features/player/domain/playback_session.dart';
import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:alloy/features/player/presentation/track_preloader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_notifier.g.dart';

/// Holds the engine that currently drives playback.
///
/// Bootstrap installs the platform engine; the onboarding replaces it with one
/// that owns the media session once the notification permission is granted, so
/// the notification does not need an app restart.
final playbackEngineHolderProvider =
    NotifierProvider<PlaybackEngineHolder, PlaybackEngine>(
      () => throw UnimplementedError(
        'playbackEngineHolderProvider must be overridden during bootstrap',
      ),
    );

/// Engine the player drives right now.
final playbackEngineProvider = Provider<PlaybackEngine>((ref) {
  return ref.watch(playbackEngineHolderProvider);
});

/// Mutable holder of the playback engine.
final class PlaybackEngineHolder extends Notifier<PlaybackEngine> {
  /// Creates a holder that starts with [PlaybackEngine].
  new(this._initial);

  /// Engine installed before the first build.
  final PlaybackEngine _initial;

  @override
  PlaybackEngine build() => _initial;

  /// Installs [engine] and returns the one it replaced.
  ///
  /// The caller decides when to dispose the previous engine, so a swap never
  /// releases a player that is still draining its last events.
  PlaybackEngine replace(PlaybackEngine engine) {
    final previous = state;
    state = engine;
    return previous;
  }
}

/// Records counted plays; bootstrap overrides it with the library repository.
///
/// The no-op default keeps tests and previews working without a database.
final playRecorderProvider = Provider<PlayRecorder>(
  (ref) => const NoopPlayRecorder(),
);

/// Persists the playback session; bootstrap overrides it with the Drift one.
///
/// The in-memory default keeps tests and previews working without a database.
final playbackRepositoryProvider = Provider<PlaybackRepository>(
  (ref) => InMemoryPlaybackRepository(),
);

/// Looks up stored tracks when restoring the saved queue.
///
/// Bootstrap overrides it with the library; the empty default keeps tests and
/// previews working without a database.
final trackLookupProvider = Provider<TrackLookup>(
  (ref) => const NoopTrackLookup(),
);

/// Exposes playback state and actions to the UI.
@Riverpod(keepAlive: true)
class PlayerNotifier extends _$PlayerNotifier {
  /// Track whose listening time is being counted.
  String? _countedTrackId;

  /// Real time the counted track has played since it started or was seeked.
  final _listening = Stopwatch();

  /// Whether the counted track already recorded its play.
  bool _playRecorded = false;

  /// Track whose start was already recorded in this session.
  String? _startedTrackId;

  /// Track whose completion was already recorded in this session.
  String? _completedTrackId;

  /// Last position seen, used to spot seeks.
  Duration? _lastPosition;

  /// Whether the saved session is being loaded; writes are held until it ends.
  bool _restoring = false;

  /// Whether a session write is in flight.
  bool _persisting = false;

  /// Whether another write was requested while one was in flight.
  bool _persistAgain = false;

  /// Sequence of queue loads; a newer load supersedes the one in flight.
  ///
  /// Loading another queue interrupts the previous `setAudioSources`, which
  /// throws an interruption in the older call. That interruption is expected,
  /// so its result is dropped instead of reported as an error.
  var _loadRequest = 0;

  /// Whether a queue move is in flight.
  ///
  /// `moveAudioSource` broadcasts the new sequence before the platform moves
  /// the current index, so for a frame the engine reports the index the track
  /// had in the old order. While a move is in flight the optimistic order
  /// wins, which keeps the highlight on the same row instead of flashing a
  /// neighbour. Cleared when the engine confirms the move (or by
  /// [_reorderTimeout] if that confirmation never arrives).
  var _reordering = false;

  /// Safety net that drops [_reordering] if the engine never confirms.
  Timer? _reorderTimeout;

  /// Last snapshot handed to the UI.
  PlaybackState? _latest;

  /// Whether [build] finished, so events may be written to [state].
  var _ready = false;

  /// Whether the notifier was disposed.
  var _disposed = false;

  /// Publishes [next], folding events that arrive while [build] still runs.
  void _publish(PlaybackState next) {
    _latest = next;
    if (_ready && !_disposed) state = AsyncData(next);
  }

  /// Whether [next] shows the queue, index and track currently on screen.
  bool _orderMatches(PlaybackState next) {
    final latest = _latest;
    if (latest == null) return true;
    return next.queueIndex == latest.queueIndex &&
        next.track?.id == latest.track?.id &&
        listEquals(next.queue, latest.queue);
  }

  /// Keeps the order on screen while the engine is mid-move.
  PlaybackState _keepOrder(PlaybackState next) {
    final latest = _latest!;
    return next.copyWith(
      queue: latest.queue,
      queueIndex: latest.queueIndex,
      track: latest.track,
    );
  }

  @override
  FutureOr<PlaybackState> build() {
    final engine = ref.watch(playbackEngineProvider);
    final recorder = ref.watch(playRecorderProvider);
    final sessions = ref.watch(playbackRepositoryProvider);
    final library = ref.watch(trackLookupProvider);
    _ready = false;
    _disposed = false;
    _publish(engine.currentState);

    void playbackChanged(PlaybackState next) {
      if (next.playing) {
        // A restored session that sits paused never gets here, so only a
        // track that actually sounded counts as started.
        final track = next.track;
        if (track != null && track.id != _startedTrackId) {
          _startedTrackId = track.id;
          // Opened tracks are outside the library, so they leave no history.
          if (!isOpenedTrack(track)) {
            unawaited(recorder.recordStart(track.id));
          }
        }
        if (!_listening.isRunning) _listening.start();
      } else {
        // A seek while paused must not count as listening; the next position
        // event starts a fresh baseline.
        _listening.stop();
        _lastPosition = null;
      }
      // The end of the whole queue is the last chance to see a completion;
      // per-track ends are caught by the position check instead.
      final completedTrack = next.track;
      if (next.processingState == PlaybackProcessingState.completed &&
          completedTrack != null &&
          completedTrack.id != _completedTrackId) {
        _completedTrackId = completedTrack.id;
        if (!isOpenedTrack(completedTrack)) {
          unawaited(recorder.recordComplete(completedTrack.id));
        }
      }
    }

    void trackChanged(Track? track) {
      if (track?.id == _countedTrackId) return;
      _countedTrackId = track?.id;
      _playRecorded = false;
      _listening.reset();
      _lastPosition = null;
    }

    void positionChanged(Duration position) {
      final previous = _lastPosition;
      _lastPosition = position;
      if (previous == null) return;
      final moved = position - previous;
      if (moved < Duration.zero) {
        _listening.reset();
        // Wrapping back to the top (repeat one, or a seek to the start) starts
        // the track again, so it can be counted once more.
        if (position < playSeekTolerance) _playRecorded = false;
        return;
      }
      // Jumping far ahead is a seek, not listening.
      if (moved > playSeekTolerance) {
        _listening.reset();
        return;
      }
      // Position updates stop a fraction of a second short of the duration,
      // so the last events of a track that played to the end still count.
      final current = engine.currentState;
      final duration = current.duration;
      final track = current.track;
      if (duration != null &&
          duration > Duration.zero &&
          position >= duration - playCompletionTolerance &&
          track != null &&
          track.id != _completedTrackId) {
        _completedTrackId = track.id;
        if (!isOpenedTrack(track)) {
          unawaited(recorder.recordComplete(track.id));
        }
      }
      if (_playRecorded || _countedTrackId == null) return;
      if (_listening.elapsed < playCountThreshold) return;
      _playRecorded = true;
      if (track != null && !isOpenedTrack(track)) {
        unawaited(recorder.recordPlay(_countedTrackId!));
      }
    }

    final subscriptions = <StreamSubscription<Object?>>[
      engine.stateStream.listen((next) {
        playbackChanged(next);
        var state = next;
        if (_reordering) {
          if (_orderMatches(next)) {
            // The engine caught up with the move; its snapshot wins from here.
            _reorderTimeout?.cancel();
            _reordering = false;
          } else {
            state = _keepOrder(next);
          }
        }
        _publish(state);
        // Pausing or stopping is a good moment to keep the position.
        if (!state.playing) unawaited(_persist(engine, sessions));
      }),
      engine.currentTrackStream.listen((track) {
        if (_reordering) return;
        trackChanged(track);
        _publish(_latest!.copyWith(track: track));
        unawaited(_persist(engine, sessions));
      }),
      engine.positionStream.listen((position) {
        positionChanged(position);
        _publish(_latest!.copyWith(position: position));
      }),
    ];

    final saveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_disposed) return;
      if (engine.currentState.playing) {
        unawaited(_persistPosition(engine, sessions));
      }
    });

    ref.onDispose(() {
      _disposed = true;
      _reorderTimeout?.cancel();
      saveTimer.cancel();
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
    });

    // Bootstrap restores the saved session before `runApp`, so a normal launch
    // already has the queue loaded and the mini-player can render on the first
    // frame. A fresh engine (first launch or a failed preload) still restores
    // asynchronously before exposing the first state.
    Future<PlaybackState> restoreThenExpose() async {
      await _restore(engine, sessions.current, library);
      _ready = true;
      // The engine is the source of truth; the last stream event may not have
      // reached the latest snapshot yet when the seek completes.
      return engine.currentState;
    }

    if (engine.currentState.queue.isEmpty) return restoreThenExpose();

    _ready = true;
    return _latest!;
  }

  /// Loads [tracks] and starts playing the one at [index].
  Future<void> loadQueueAndPlay(List<Track> tracks, int index) async {
    if (tracks.isEmpty) return;
    final engine = ref.read(playbackEngineProvider);
    final request = ++_loadRequest;
    final loaded = await engine.loadQueue(tracks, initialIndex: index);
    if (request != _loadRequest) return;
    _report(loaded);
    if (loaded.isErr) return;
    // play() completes when playback stops, so awaiting it would hold the
    // session write until the listener pauses.
    unawaited(engine.play().then(_report));
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Loads [tracks] at [index] without starting playback, seeks to [position]
  /// and resumes only when [playing] is true.
  ///
  /// Discover uses it to bring the previous queue back on leaving without its
  /// own deck sounding for a moment.
  Future<void> loadQueueAndSeek(
    List<Track> tracks,
    int index,
    Duration position, {
    required bool playing,
  }) async {
    if (tracks.isEmpty) return;
    final engine = ref.read(playbackEngineProvider);
    final request = ++_loadRequest;
    final loaded = await engine.loadQueue(tracks, initialIndex: index);
    if (request != _loadRequest) return;
    _report(loaded);
    if (loaded.isErr) return;
    final sought = await engine.seek(position);
    if (request != _loadRequest) return;
    _report(sought);
    if (sought.isErr) return;
    // Issued after the seek, so the restored track never sounds from zero.
    if (playing) unawaited(engine.play().then(_report));
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Inserts [track] right after the one on screen, or moves it there when it
  /// is already queued.
  ///
  /// The engine adds or moves the source in place, so playback never stops and
  /// a shuffled queue keeps the order it already had. With an empty queue the
  /// track is loaded and starts playing.
  Future<void> playNext(Track track) async {
    final current = state.value;
    if (current == null || current.queue.isEmpty) {
      await loadQueueAndPlay([track], 0);
      return;
    }
    final engine = ref.read(playbackEngineProvider);
    final inserted = await engine.insertAfterCurrent(track);
    _report(inserted);
    if (inserted.isErr) return;
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Appends [track] to the end of the queue unless it is already queued.
  ///
  /// With an empty queue the track is loaded and starts playing.
  Future<void> addToQueue(Track track) async {
    final current = state.value;
    if (current == null || current.queue.isEmpty) {
      await loadQueueAndPlay([track], 0);
      return;
    }
    final engine = ref.read(playbackEngineProvider);
    final inserted = await engine.appendToQueue(track);
    _report(inserted);
    if (inserted.isErr) return;
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Loads [tracks] in shuffle mode, starting at a random track.
  Future<void> shuffleAll(List<Track> tracks) async {
    if (tracks.isEmpty) return;
    final engine = ref.read(playbackEngineProvider);
    final loaded = await engine.loadQueue(
      tracks,
      initialIndex: Random().nextInt(tracks.length),
    );
    _report(loaded);
    if (loaded.isErr) return;
    _report(await engine.setShuffle(true));
    _report(await engine.play());
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Pauses when playing, resumes otherwise.
  Future<void> togglePlayPause() async {
    final current = state.value;
    if (current == null) return;
    final engine = ref.read(playbackEngineProvider);
    _report(await (current.playing ? engine.pause() : engine.play()));
    if (current.playing) {
      await _persist(engine, ref.read(playbackRepositoryProvider));
    }
  }

  /// Pauses playback; unlike [togglePlayPause] it never resumes.
  Future<void> pause() async {
    final engine = ref.read(playbackEngineProvider);
    _report(await engine.pause());
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Skips to the next track, starting it when playback was paused.
  Future<void> next() async {
    final wasPlaying = state.value?.playing ?? false;
    unawaited(ref.read(trackPreloaderProvider).preload(_neighbor(1)));
    final engine = ref.read(playbackEngineProvider);
    final skipped = await engine.skipNext();
    _report(skipped);
    if (skipped.isErr || wasPlaying) return;
    _report(await engine.play());
  }

  /// Skips to the previous track.
  Future<void> previous() async {
    unawaited(ref.read(trackPreloaderProvider).preload(_neighbor(-1)));
    _report(await ref.read(playbackEngineProvider).skipPrevious());
  }

  /// Jumps to [index] in the queue and starts it.
  ///
  /// Tapping the track that is already playing pauses it instead.
  Future<void> playQueueItem(int index) async {
    final current = state.value;
    if (current == null || index < 0 || index >= current.queue.length) return;
    final engine = ref.read(playbackEngineProvider);
    if (index == current.queueIndex && current.playing) {
      _report(await engine.pause());
      await _persist(engine, ref.read(playbackRepositoryProvider));
      return;
    }
    final skipped = await engine.skipToQueueItem(index);
    _report(skipped);
    if (skipped.isErr) return;
    _report(await engine.play());
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Moves the queue item at [oldIndex] to [newIndex].
  ///
  /// The list updates on the drop frame so it never snaps back; the engine
  /// then moves the source in place, so playback is not reloaded or restarted.
  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    final current = state.value;
    if (current == null) return;
    final queue = current.queue;
    if (oldIndex < 0 || oldIndex >= queue.length) return;
    if (newIndex < 0 || newIndex >= queue.length) return;
    if (oldIndex == newIndex) return;
    final currentIndex = current.queueIndex;
    final currentTrack =
        currentIndex == null || currentIndex < 0 || currentIndex >= queue.length
        ? null
        : queue[currentIndex];
    final reordered = List<Track>.of(queue);
    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    final movedIndex = currentTrack == null
        ? currentIndex
        : reordered.indexWhere((track) => identical(track, currentTrack));
    final resolvedIndex = movedIndex == null || movedIndex < 0
        ? currentIndex
        : movedIndex;
    // Optimistic update: the ReorderableListView rebuilds with the new order
    // on the drop frame instead of snapping back to the old snapshot.
    _publish(current.copyWith(queue: reordered, queueIndex: resolvedIndex));
    final engine = ref.read(playbackEngineProvider);
    _reordering = true;
    _reorderTimeout?.cancel();
    _reorderTimeout = Timer(
      const Duration(milliseconds: 500),
      () => _reordering = false,
    );
    final result = await engine.reorderQueue(oldIndex, newIndex);
    if (result.isErr) {
      _reorderTimeout?.cancel();
      _reordering = false;
      _report(result);
      _publish(engine.currentState);
      return;
    }
    final moved = engine.currentState;
    if (_orderMatches(moved)) {
      // The platform already applied the move: its snapshot is authoritative.
      _reorderTimeout?.cancel();
      _reordering = false;
      _publish(moved);
    } else {
      // Still catching up; the listener publishes the engine snapshot as soon
      // as it lands on the moved index.
      _publish(_keepOrder(moved));
    }
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Seeks inside the current track.
  Future<void> seek(Duration position) async {
    final engine = ref.read(playbackEngineProvider);
    _report(await engine.seek(position));
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Enables or disables shuffle for the queue.
  Future<void> setShuffle(bool enabled) async {
    final engine = ref.read(playbackEngineProvider);
    _report(await engine.setShuffle(enabled));
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Changes how the queue repeats.
  Future<void> setRepeatMode(RepeatMode mode) async {
    final engine = ref.read(playbackEngineProvider);
    _report(await engine.setRepeatMode(mode));
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Stops playback.
  Future<void> stop() async {
    final engine = ref.read(playbackEngineProvider);
    _report(await engine.stop());
    await _persist(engine, ref.read(playbackRepositoryProvider));
  }

  /// Queue neighbour [offset] positions from the current track, wrapping.
  Track? _neighbor(int offset) {
    final current = state.value;
    final queue = current?.queue;
    final index = current?.queueIndex;
    if (queue == null || index == null || queue.isEmpty) return null;
    if (index < 0 || index >= queue.length) return null;
    final length = queue.length;
    return queue[(index + offset + length) % length];
  }

  /// Loads the saved session into a fresh engine without starting playback.
  Future<void> _restore(
    PlaybackEngine engine,
    PlaybackSession session,
    TrackLookup library,
  ) async {
    _restoring = true;
    try {
      final failure = (await restorePlaybackSession(
        engine: engine,
        session: session,
        library: library,
      )).failureOrNull;
      if (failure == null) return;
      Logger.error(
        failure.message ?? 'Could not restore the playback queue',
        error: failure.cause,
        stackTrace: failure.stackTrace,
      );
    } finally {
      _restoring = false;
    }
  }

  /// Saves only how far the current track has played.
  ///
  /// The periodic checkpoint uses it so a large queue is not rewritten every
  /// few seconds; structural changes still go through [_persist].
  Future<void> _persistPosition(
    PlaybackEngine engine,
    PlaybackRepository sessions,
  ) async {
    if (_restoring) return;
    final current = engine.currentState;
    if (current.queue.isEmpty) return;
    final failure = (await sessions.savePosition(
      current.position.inMilliseconds,
    )).failureOrNull;
    if (failure == null) return;
    Logger.error(
      failure.message ?? 'Could not save the playback position',
      error: failure.cause,
      stackTrace: failure.stackTrace,
    );
  }

  /// Saves the engine snapshot, coalescing bursts of events into one write.
  Future<void> _persist(
    PlaybackEngine engine,
    PlaybackRepository sessions,
  ) async {
    if (_restoring) return;
    if (_persisting) {
      _persistAgain = true;
      return;
    }
    _persisting = true;
    try {
      do {
        _persistAgain = false;
        final current = engine.currentState;
        // An empty engine has nothing worth remembering; keeping the saved
        // session also covers the window before restore finishes.
        final sequence = current.originalQueue;
        if (sequence.isEmpty) break;
        final session = PlaybackSession(
          trackIds: [for (final track in sequence) track.id],
          queueIndex: current.originalIndex,
          positionMs: current.position.inMilliseconds,
          shuffle: current.shuffle,
          repeatMode: current.repeatMode,
        );
        // Startup emits a burst of state events that all describe the session
        // just restored; skipping equal snapshots avoids rewriting the queue.
        if (session == sessions.current) break;
        final failure = (await sessions.save(session)).failureOrNull;
        if (failure == null) continue;
        Logger.error(
          failure.message ?? 'Could not save the playback session',
          error: failure.cause,
          stackTrace: failure.stackTrace,
        );
        break;
      } while (_persistAgain);
    } finally {
      _persisting = false;
    }
  }

  void _report(Result<void> result) {
    final failure = result.failureOrNull;
    if (failure == null) return;
    Logger.error(
      failure.message ?? 'Playback command failed',
      error: failure.cause,
      stackTrace: failure.stackTrace,
    );
    state = AsyncError(failure, failure.stackTrace ?? StackTrace.current);
  }
}
