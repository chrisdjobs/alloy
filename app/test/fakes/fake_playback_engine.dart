import 'dart:async';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/domain/equalizer_gain.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_state.dart';

/// In-memory [PlaybackEngine] for notifier and widget tests.
final class FakePlaybackEngine implements PlaybackEngine {
  final _states = StreamController<PlaybackState>.broadcast();
  final _positions = StreamController<Duration>.broadcast();
  final _tracks = StreamController<Track?>.broadcast();

  PlaybackState _state = const PlaybackState();

  /// Queue received by the last [loadQueue] call.
  List<Track> queue = const [];

  /// Index received by the last [loadQueue] call.
  int? initialIndex;

  /// Number of [play] calls.
  int playCalls = 0;

  /// Number of [pause] calls.
  int pauseCalls = 0;

  /// Number of [stop] calls.
  int stopCalls = 0;

  /// Number of [skipNext] calls.
  int skipNextCalls = 0;

  /// Indices received by [skipToQueueItem], in order.
  final List<int> skippedTo = [];

  /// Number of [skipPrevious] calls.
  int skipPreviousCalls = 0;

  /// Values received by [setShuffle], in order.
  final List<bool> shuffles = [];

  /// Values received by [setRepeatMode], in order.
  final List<RepeatMode> repeatModes = [];

  /// Values received by [setSpeed], in order.
  final List<double> speeds = [];

  /// Values received by [setPitch], in order.
  final List<double> pitches = [];

  /// Positions received by [seek], in order.
  final List<Duration> seeks = [];

  /// When set, the next command fails with this failure instead of running.
  Failure? nextFailure;

  @override
  PlaybackState get currentState => _state;

  @override
  Stream<PlaybackState> get stateStream => _states.stream;

  @override
  Stream<Duration> get positionStream => _positions.stream;

  @override
  Stream<Track?> get currentTrackStream => _tracks.stream;

  @override
  Future<Result<void>> loadQueue(
    List<Track> tracks, {
    int initialIndex = 0,
  }) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    queue = List.unmodifiable(tracks);
    this.initialIndex = initialIndex;
    final track = tracks[initialIndex];
    _emit(
      _state.copyWith(
        processingState: PlaybackProcessingState.ready,
        queueIndex: initialIndex,
        queueLength: tracks.length,
        queue: tracks,
        originalQueue: tracks,
        originalIndex: initialIndex,
        track: track,
        duration: track.duration,
        position: Duration.zero,
      ),
    );
    _tracks.add(track);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> insertAfterCurrent(Track track) async {
    final currentIndex = _state.queueIndex;
    final queued = queue.indexWhere((item) => item.id == track.id);
    if (queued >= 0) {
      if (currentIndex == null || currentIndex >= queue.length) {
        return const Ok<void>(null);
      }
      if (queued == currentIndex || queued == currentIndex + 1) {
        return const Ok<void>(null);
      }
      final currentAfterRemoval =
          currentIndex - (queued < currentIndex ? 1 : 0);
      final target = currentAfterRemoval + 1 > queue.length - 1
          ? queue.length - 1
          : currentAfterRemoval + 1;
      return await reorderQueue(queued, target);
    }
    return await _insert(
      track,
      currentIndex == null || currentIndex >= queue.length
          ? queue.length
          : currentIndex + 1,
    );
  }

  @override
  Future<Result<void>> appendToQueue(Track track) async {
    if (queue.any((item) => item.id == track.id)) {
      return const Ok<void>(null);
    }
    return await _insert(track, queue.length);
  }

  Future<Result<void>> _insert(Track track, int index) async {
    final failure = _takeFailure();
    if (failure != null) return failure;
    if (queue.isEmpty) return await loadQueue([track]);

    final at = index < 0 ? 0 : (index > queue.length ? queue.length : index);
    final inserted = List<Track>.of(queue)..insert(at, track);
    final currentIndex = _state.queueIndex;
    final shifted = currentIndex != null && at <= currentIndex
        ? currentIndex + 1
        : currentIndex;
    queue = List.unmodifiable(inserted);
    _emit(
      _state.copyWith(
        queue: inserted,
        queueLength: inserted.length,
        originalQueue: inserted,
        queueIndex: shifted,
        originalIndex: shifted,
      ),
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> reorderQueue(int oldIndex, int newIndex) async {
    final failure = _takeFailure();
    if (failure != null) return failure;
    if (oldIndex < 0 || oldIndex >= queue.length) {
      return const Ok<void>(null);
    }
    if (newIndex < 0 || newIndex >= queue.length) {
      return const Ok<void>(null);
    }
    if (oldIndex == newIndex) return const Ok<void>(null);

    final reordered = List<Track>.of(queue);
    final currentIndex = _state.queueIndex;
    final currentTrack =
        currentIndex == null ||
            currentIndex < 0 ||
            currentIndex >= reordered.length
        ? null
        : reordered[currentIndex];
    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    queue = List.unmodifiable(reordered);
    final movedIndex = currentTrack == null
        ? currentIndex
        : reordered.indexWhere((track) => identical(track, currentTrack));
    _emit(
      _state.copyWith(
        queue: reordered,
        queueIndex: movedIndex,
        originalQueue: reordered,
        originalIndex: movedIndex,
        track: currentTrack ?? _state.track,
      ),
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> play() async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    playCalls++;
    _emit(_state.copyWith(playing: true));
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> pause() async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    pauseCalls++;
    _emit(_state.copyWith(playing: false));
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> seek(Duration position) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    seeks.add(position);
    _emit(_state.copyWith(position: position));
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> stop() async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    stopCalls++;
    _emit(
      _state.copyWith(
        playing: false,
        processingState: PlaybackProcessingState.idle,
      ),
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> skipNext() async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    skipNextCalls++;
    _moveTo((_state.queueIndex ?? 0) + 1);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> skipToQueueItem(int index) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    skippedTo.add(index);
    _moveTo(index);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> skipPrevious() async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    skipPreviousCalls++;
    _moveTo((_state.queueIndex ?? 0) - 1);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setShuffle(bool enabled) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    shuffles.add(enabled);
    _emit(_state.copyWith(shuffle: enabled));
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setRepeatMode(RepeatMode mode) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    repeatModes.add(mode);
    _emit(_state.copyWith(repeatMode: mode));
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setSpeed(double speed) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    speeds.add(speed);
    _emit(_state.copyWith(speed: speed));
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setPitch(double pitch) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    pitches.add(pitch);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> applyEqualizer({
    required bool enabled,
    required List<EqualizerGain> gains,
  }) async {
    final failure = _takeFailure();
    if (failure != null) return failure;

    equalizerEnabled = enabled;
    equalizerGains = List.unmodifiable(gains);
    return const Ok<void>(null);
  }

  /// Whether the last [applyEqualizer] call enabled the equalizer.
  bool equalizerEnabled = false;

  /// Curve received by the last [applyEqualizer] call.
  List<EqualizerGain> equalizerGains = const [];

  @override
  AudioOutputMode get audioOutputMode => AudioOutputMode.unsupported;

  @override
  Future<Result<List<AudioOutput>>> audioOutputs() async =>
      const Ok<List<AudioOutput>>([]);

  @override
  Future<Result<void>> setAudioOutput(String outputId) async => const Err(
    Failure.unknown(message: 'The fake engine does not choose outputs'),
  );

  /// Emits [position] on [positionStream] without going through [seek].
  void emitPosition(Duration position) {
    _emit(_state.copyWith(position: position));
    _positions.add(position);
  }

  /// Emits [track] on [currentTrackStream].
  void emitTrack(Track? track) {
    _emit(_state.copyWith(track: track));
    _tracks.add(track);
  }

  @override
  Future<void> dispose() async {
    await _states.close();
    await _positions.close();
    await _tracks.close();
  }

  Result<void>? _takeFailure() {
    final failure = nextFailure;
    if (failure == null) return null;
    nextFailure = null;
    return Err<void>(failure);
  }

  void _emit(PlaybackState next) {
    _state = next;
    _states.add(next);
  }

  void _moveTo(int index) {
    if (index < 0 || index >= queue.length) return;
    final track = queue[index];
    _emit(
      _state.copyWith(
        queueIndex: index,
        originalIndex: index,
        track: track,
        duration: track.duration,
        position: Duration.zero,
      ),
    );
    _tracks.add(track);
  }
}
