import 'dart:async';
import 'dart:math';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/play_recorder.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_notifier.g.dart';

/// Engine behind the player; bootstrap overrides it with the platform engine.
final playbackEngineProvider = Provider<PlaybackEngine>((ref) {
  throw UnimplementedError(
    'playbackEngineProvider must be overridden during bootstrap',
  );
});

/// Records counted plays; bootstrap overrides it with the library repository.
///
/// The no-op default keeps tests and previews working without a database.
final playRecorderProvider = Provider<PlayRecorder>(
  (ref) => const NoopPlayRecorder(),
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

  /// Last position seen, used to spot seeks.
  Duration? _lastPosition;

  @override
  Future<PlaybackState> build() async {
    final engine = ref.watch(playbackEngineProvider);
    final recorder = ref.watch(playRecorderProvider);
    var ready = false;
    var disposed = false;
    var latest = engine.currentState;

    // Events emitted while build is still running are folded into `latest`
    // instead of being written to `state`, which is not initialized yet.
    void publish(PlaybackState next) {
      latest = next;
      if (ready && !disposed) state = AsyncData(next);
    }

    void playbackChanged(PlaybackState next) {
      if (next.playing) {
        if (!_listening.isRunning) _listening.start();
      } else {
        // A seek while paused must not count as listening; the next position
        // event starts a fresh baseline.
        _listening.stop();
        _lastPosition = null;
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
      if (_playRecorded || _countedTrackId == null) return;
      if (_listening.elapsed < playCountThreshold) return;
      _playRecorded = true;
      unawaited(recorder.recordPlay(_countedTrackId!));
    }

    final subscriptions = <StreamSubscription<Object?>>[
      engine.stateStream.listen((next) {
        playbackChanged(next);
        publish(next);
      }),
      engine.currentTrackStream.listen((track) {
        trackChanged(track);
        publish(latest.copyWith(track: track));
      }),
      engine.positionStream.listen((position) {
        positionChanged(position);
        publish(latest.copyWith(position: position));
      }),
    ];

    ref.onDispose(() {
      disposed = true;
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
    });

    ready = true;
    return latest;
  }

  /// Loads [tracks] and starts playing the one at [index].
  Future<void> loadQueueAndPlay(List<Track> tracks, int index) async {
    if (tracks.isEmpty) return;
    final engine = ref.read(playbackEngineProvider);
    final loaded = await engine.loadQueue(tracks, initialIndex: index);
    _report(loaded);
    if (loaded.isErr) return;
    _report(await engine.play());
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
  }

  /// Pauses when playing, resumes otherwise.
  Future<void> togglePlayPause() async {
    final current = state.value;
    if (current == null) return;
    final engine = ref.read(playbackEngineProvider);
    _report(await (current.playing ? engine.pause() : engine.play()));
  }

  /// Skips to the next track.
  Future<void> next() async {
    _report(await ref.read(playbackEngineProvider).skipNext());
  }

  /// Skips to the previous track.
  Future<void> previous() async {
    _report(await ref.read(playbackEngineProvider).skipPrevious());
  }

  /// Seeks inside the current track.
  Future<void> seek(Duration position) async {
    _report(await ref.read(playbackEngineProvider).seek(position));
  }

  /// Enables or disables shuffle for the queue.
  Future<void> setShuffle(bool enabled) async {
    _report(await ref.read(playbackEngineProvider).setShuffle(enabled));
  }

  /// Changes how the queue repeats.
  Future<void> setRepeatMode(RepeatMode mode) async {
    _report(await ref.read(playbackEngineProvider).setRepeatMode(mode));
  }

  /// Stops playback.
  Future<void> stop() async {
    _report(await ref.read(playbackEngineProvider).stop());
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
