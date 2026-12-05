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
/// Only the track the player already holds can be previewed. When the stretch
/// ends, or the listener stops it, playback returns to the position and play
/// state it had before the preview.
final class PlayerSegmentPreview implements SegmentPreview {
  /// Creates the preview over the engine returned by [engine].
  new({required PlaybackEngine Function() engine}) : _engineOf = engine;

  final PlaybackEngine Function() _engineOf;
  final _playing = StreamController<bool>.broadcast();

  PlaybackEngine? _engine;
  StreamSubscription<PlaybackState>? _stateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  var _active = false;

  /// Whether playback has actually sounded since the seek.
  var _sounding = false;

  String? _trackId;
  Duration _end = Duration.zero;
  Duration _origin = Duration.zero;
  var _wasPlaying = false;

  @override
  bool get playing => _active;

  @override
  Stream<bool> get playingStream => _playing.stream;

  @override
  Future<bool> play(
    Track track, {
    required Duration start,
    required Duration end,
  }) async {
    final engine = _engineOf();
    // A previous clip has to restore its position before the new one starts.
    await stop();
    final current = engine.currentState;
    if (current.track?.id != track.id) return false;

    _engine = engine;
    _trackId = track.id;
    _end = end;
    _origin = current.position;
    _wasPlaying = current.playing;
    _active = true;
    _sounding = false;
    _emit(true);
    _stateSubscription = engine.stateStream.listen(_onState);

    final sought = await engine.seek(start);
    if (!_active) return true;
    if (sought.isErr) {
      _cancel();
      return false;
    }
    // Only positions read after the seek are watched, so a tick queued from
    // the old position can never end the clip early.
    _positionSubscription = engine.positionStream.listen(_onPosition);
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
  }

  @override
  Future<void> stop() => _finish();

  void _onState(PlaybackState state) {
    if (!_active) return;
    if (state.track?.id != _trackId) {
      _cancel();
      return;
    }
    if (state.playing) {
      _sounding = true;
    } else if (_sounding) {
      _cancel();
    }
  }

  void _onPosition(Duration position) {
    if (!_active) return;
    if (position >= _end) unawaited(_finish());
  }

  /// Ends the clip and returns playback to where the listener was.
  Future<void> _finish() async {
    if (!_active) return;
    final engine = _engine;
    final trackId = _trackId;
    final origin = _origin;
    final wasPlaying = _wasPlaying;
    _deactivate();
    if (engine == null) return;
    await engine.pause();
    // The track may have ended at the edge of the clip; never seek the next
    // song to a position that belongs to this one.
    if (engine.currentState.track?.id != trackId) return;
    await engine.seek(origin);
    if (wasPlaying) unawaited(engine.play());
  }

  /// Drops the clip because playback moved on its own; the listener's new
  /// state wins and nothing is restored.
  void _cancel() {
    if (!_active) return;
    _deactivate();
  }

  void _deactivate() {
    _active = false;
    _sounding = false;
    _engine = null;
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
    if (_active) unawaited(_finish());
    unawaited(_stateSubscription?.cancel());
    _stateSubscription = null;
    unawaited(_positionSubscription?.cancel());
    _positionSubscription = null;
    unawaited(_playing.close());
  }
}
