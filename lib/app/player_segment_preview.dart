import 'dart:async';

import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/share/domain/segment_preview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Segment preview backed by the player that is already running.
final segmentPreviewProvider = Provider<SegmentPreview>((ref) {
  final preview = PlayerSegmentPreview(
    engine: () => ref.read(playbackEngineProvider),
  );
  ref.onDispose(preview.dispose);
  return preview;
});

/// Plays the chosen stretch through the live player.
///
/// The shared track is loaded when the player holds another one, so the
/// segment can be heard from any screen. The queue, position and play state
/// found before the preview come back when it ends or is stopped.
final class PlayerSegmentPreview implements SegmentPreview {
  /// Creates the preview over the engine returned by [engine].
  new({required PlaybackEngine Function() engine}) : _engineOf = engine;

  final PlaybackEngine Function() _engineOf;
  final _playing = StreamController<bool>.broadcast();
  final _position = StreamController<Duration>.broadcast();

  /// Serializes play and stop, so a load never overlaps a restore.
  Future<void> _chain = Future<void>.value();

  PlaybackEngine? _engine;
  StreamSubscription<PlaybackState>? _stateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  var _active = false;
  var _disposed = false;

  /// Whether playback has actually sounded since the seek.
  var _sounding = false;

  /// Snapshot replaced to preview another track, restored when the clip ends.
  PlaybackState? _previous;

  String? _trackId;
  Duration _end = Duration.zero;
  Duration _origin = Duration.zero;
  var _wasPlaying = false;

  @override
  bool get playing => _active;

  @override
  Stream<bool> get playingStream => _playing.stream;

  @override
  Stream<Duration> get positionStream => _position.stream;

  @override
  Future<bool> play(
    Track track, {
    required Duration start,
    required Duration end,
  }) {
    return _enqueue(() async {
      if (_disposed) return false;
      // A previous clip has to restore its position before the new one starts.
      await _finish();
      if (_disposed) return false;
      final engine = _engineOf();
      final current = engine.currentState;
      final holds = current.queue.isNotEmpty && current.track?.id == track.id;

      _engine = engine;
      _trackId = track.id;
      _end = end;
      _origin = holds ? current.position : Duration.zero;
      _wasPlaying = holds && current.playing;
      _previous = holds ? null : current;
      _active = true;
      _sounding = false;

      if (!holds) {
        // Loading keeps the old source audible on some backends; pausing first
        // keeps the clip from starting at zero for a moment.
        if (current.playing) await engine.pause();
        final loaded = await engine.loadQueue([track]);
        if (_disposed) return true;
        if (loaded.isErr) {
          final restore = _previous;
          _deactivate();
          if (restore != null && restore.originalQueue.isNotEmpty) {
            await _restore(engine, restore);
          }
          return false;
        }
      }

      _emit(true);
      _stateSubscription = engine.stateStream.listen(_onState);
      final sought = await engine.seek(start);
      if (!_active) return false;
      if (sought.isErr) {
        _cancel();
        return false;
      }
      // Only positions read after the seek are watched, so a tick queued from
      // the old position can never end the clip early.
      _positionSubscription = engine.positionStream.listen(_onPosition);
      _emitPosition(start);
      if (!engine.currentState.playing) {
        // `play` completes when playback stops on some backends, so it is not
        // awaited; a failure only has to end the preview.
        unawaited(
          engine.play().then((played) {
            if (played.isErr && _active) _cancel();
          }),
        );
      }
      return true;
    });
  }

  @override
  Future<void> stop() => _enqueue(_finish);

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _chain.then((_) => action());
    _chain = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void _onState(PlaybackState state) {
    if (!_active) return;
    if (state.track?.id != _trackId) {
      _cancel();
      return;
    }
    if (state.playing) {
      _sounding = true;
      return;
    }
    if (!_sounding) return;
    // Reaching the end is the clip finishing, not the listener stopping it.
    _cancel(resume: state.processingState == PlaybackProcessingState.completed);
  }

  void _onPosition(Duration position) {
    if (!_active) return;
    _emitPosition(position);
    if (position >= _end) unawaited(stop());
  }

  void _emitPosition(Duration position) {
    if (_position.isClosed) return;
    _position.add(position);
  }

  /// Ends the clip and returns playback to where the listener was.
  Future<void> _finish() async {
    if (!_active) return;
    final engine = _engine;
    final previous = _previous;
    final trackId = _trackId;
    final origin = _origin;
    final wasPlaying = _wasPlaying;
    _deactivate();
    if (engine == null) return;
    if (previous != null && previous.originalQueue.isNotEmpty) {
      await _restore(engine, previous);
      return;
    }
    await engine.pause();
    // The track may have ended at the edge of the clip; never seek the next
    // song to a position that belongs to this one.
    if (engine.currentState.track?.id != trackId) return;
    await engine.seek(origin);
    if (wasPlaying) unawaited(engine.play());
  }

  /// Puts back the queue, position and play state found before the preview.
  ///
  /// [resume] is false when the listener moved on their own; then the restored
  /// track stays paused instead of taking playback over again.
  Future<void> _restore(
    PlaybackEngine engine,
    PlaybackState previous, {
    bool resume = true,
  }) async {
    await engine.pause();
    var index = previous.originalIndex ?? 0;
    if (index >= previous.originalQueue.length) {
      index = previous.originalQueue.length - 1;
    }
    if (index < 0) index = 0;
    final loaded = await engine.loadQueue(
      previous.originalQueue,
      initialIndex: index,
    );
    if (loaded.isErr) return;
    await engine.setShuffle(previous.shuffle);
    await engine.setRepeatMode(previous.repeatMode);
    await engine.seek(previous.position);
    if (resume && previous.playing) unawaited(engine.play());
  }

  /// Drops the clip because playback moved on its own; the listener's new
  /// state wins. [resume] brings the replaced queue back only when the clip
  /// simply reached its end.
  void _cancel({bool resume = false}) {
    if (!_active) return;
    final engine = _engine;
    final previous = _previous;
    _deactivate();
    if (engine == null) return;
    if (previous != null && previous.originalQueue.isNotEmpty) {
      unawaited(_enqueue(() => _restore(engine, previous, resume: resume)));
    }
  }

  void _deactivate() {
    _active = false;
    _sounding = false;
    _engine = null;
    _previous = null;
    unawaited(_stateSubscription?.cancel());
    _stateSubscription = null;
    unawaited(_positionSubscription?.cancel());
    _positionSubscription = null;
    _emit(false);
  }

  void _emit(bool playing) {
    if (_playing.isClosed) return;
    _playing.add(playing);
  }

  /// Releases the preview; an active clip is stopped before the stream closes.
  void dispose() {
    _disposed = true;
    unawaited(_enqueue(_finish));
    unawaited(_stateSubscription?.cancel());
    _stateSubscription = null;
    unawaited(_positionSubscription?.cancel());
    _positionSubscription = null;
    unawaited(_playing.close());
    unawaited(_position.close());
  }
}
