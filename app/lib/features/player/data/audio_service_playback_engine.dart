import 'dart:async';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/audio_route_channel.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/data/audio_handler.dart';
import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/domain/equalizer_gain.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:audio_service/audio_service.dart'
    show AudioServiceRepeatMode, AudioServiceShuffleMode;
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';

/// [PlaybackEngine] backed by just_audio and a [AlloyAudioHandler].
///
/// Android and Linux only differ in how the handler is started, so both
/// platform engines extend this class.
base class AudioServicePlaybackEngine implements PlaybackEngine {
  /// Creates an engine around [handler].
  ///
  /// [audioRoute] reads the outputs the host reports; hosts without that API
  /// keep the unsupported default.
  new({
    required this.handler,
    this.audioRoute = const UnsupportedAudioRouteChannel(),
  }) {
    // The Android plugin rebuilds its effects from a snapshot of the moment the
    // platform player was activated, so a session that is rebuilt mid-queue
    // would quietly drop the curve. Pushing it again on every track change
    // keeps the sound constant; with the equalizer off this does nothing.
    _equalizerWatch = handler.player.currentIndexStream.listen((_) {
      if (!_equalizerEnabled) return;
      unawaited(applyStoredEqualizer());
    });
  }

  /// Handler that owns the player and the media session.
  final AlloyAudioHandler handler;

  /// Reads the audio outputs the host reports.
  final AudioRouteChannel audioRoute;

  List<Track> _queue = const [];

  /// Whether the backend plays the shuffle order just_audio generates.
  ///
  /// The queue sheet paints the order just_audio reports, so a backend that
  /// keeps its own order cannot follow it. Android does; media_kit shuffles
  /// its own playlist and ignores the order just_audio sends.
  bool get supportsShuffleOrder => true;

  /// Re-applies the curve when the current track changes.
  late final StreamSubscription<int?> _equalizerWatch;

  /// Serializes queue reorders so the player and the track list stay in sync.
  Future<void> _queueOp = Future<void>.value();

  AudioPlayer get _player => handler.player;

  @override
  PlaybackState get currentState => _snapshot(_player.playerState);

  @override
  Stream<PlaybackState> get stateStream => Rx.combineLatest2(
    _player.playerStateStream,
    _player.sequenceStateStream,
    (_, _) => currentState,
  ).distinct();

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Track?> get currentTrackStream =>
      _player.currentIndexStream.map(_trackAt);

  @override
  Future<Result<void>> loadQueue(
    List<Track> tracks, {
    int initialIndex = 0,
  }) async {
    if (tracks.isEmpty) {
      return const Err(Failure.unknown(message: 'Cannot load an empty queue'));
    }
    if (initialIndex < 0 || initialIndex >= tracks.length) {
      return const Err(Failure.unknown(message: 'Queue index out of range'));
    }
    // The player keeps this order as its sequence; shuffle is a separate
    // permutation on top, so the loaded order is never destroyed.
    _queue = List.unmodifiable(tracks);
    final result = await _guard(
      () => handler.setPlaylist(_queue, initialIndex: initialIndex),
    );
    if (result.isErr) return result;
    _platformActive = true;
    // A queue loaded while shuffle is on starts a fresh random order with the
    // selected track at the top, which is what the sheet shows as row one.
    if (_player.shuffleModeEnabled) {
      final shuffled = await _reshuffleAroundCurrent();
      if (shuffled.isErr) return shuffled;
    }
    // The platform player only exists once a source is loaded, so the speed,
    // pitch and curve are applied again here instead of relying on the calls
    // made at startup.
    await _guard(applyStoredRate);
    await _guard(applyStoredEqualizer);
    return result;
  }

  /// Whether the platform player has loaded a source at least once.
  ///
  /// Audio effects only exist once the platform player is active, so backends
  /// wait for this before pushing their settings to the device.
  bool get platformActive => _platformActive;
  var _platformActive = false;

  @override
  Future<Result<void>> insertAfterCurrent(Track track) {
    // Serialized with the other queue edits so a quick second tap sees the
    // order the first one already published.
    final operation = _queueOp.then((_) => _insertAfterCurrent(track));
    _queueOp = operation.then<void>((_) {}, onError: (_) {});
    return operation;
  }

  Future<Result<void>> _insertAfterCurrent(Track track) async {
    final length = _queue.length;
    if (length == 0) return await loadQueue([track]);
    final effective = _player.effectiveIndices;
    final current = _player.currentIndex;
    final aligned = effective.length == length && current != null;
    final currentRow = aligned ? effective.indexOf(current) : -1;
    final queued = _queue.indexWhere((item) => item.id == track.id);
    if (queued >= 0) {
      if (!aligned) return const Ok<void>(null);
      return await _moveAfterCurrent(queued, currentRow, effective);
    }
    // A missing or unknown current track appends, which is also what an
    // insertion after the last row means.
    return await _insertTrack(track, currentRow < 0 ? length : currentRow + 1);
  }

  /// Moves the queued source at [sequenceIndex] right after the current one.
  ///
  /// [effective] maps every row the UI paints to its position in the loaded
  /// sequence, so the move happens in the order the listener sees.
  Future<Result<void>> _moveAfterCurrent(
    int sequenceIndex,
    int currentRow,
    List<int> effective,
  ) {
    final length = _queue.length;
    final row = effective.indexOf(sequenceIndex);
    if (row < 0 || currentRow < 0) return Future.value(const Ok<void>(null));
    // Already sounding, or already the next track: moving it is senseless
    // churn even when the rows differ.
    if (row == currentRow || row == currentRow + 1) {
      return Future.value(const Ok<void>(null));
    }
    // Leaving its row shifts every row below it, so the target is expressed in
    // the order the player has once the track has left its place.
    final currentAfterRemoval = currentRow - (row < currentRow ? 1 : 0);
    final target = currentAfterRemoval + 1 > length - 1
        ? length - 1
        : currentAfterRemoval + 1;
    if (_player.shuffleModeEnabled) {
      // The loaded sequence stays put; only the playing order changes, which
      // can be done without a reload.
      return _guard(() => handler.moveQueueRow(sequenceIndex, target));
    }
    return _reorderQueue(sequenceIndex, target);
  }

  @override
  Future<Result<void>> appendToQueue(Track track) {
    final operation = _queueOp.then((_) => _appendToQueue(track));
    _queueOp = operation.then<void>((_) {}, onError: (_) {});
    return operation;
  }

  Future<Result<void>> _appendToQueue(Track track) async {
    if (_queue.isEmpty) return await loadQueue([track]);
    if (_queue.any((queued) => queued.id == track.id)) {
      return const Ok<void>(null);
    }
    return await _insertTrack(track, _queue.length);
  }

  /// Inserts [track] at [row] of the order the UI paints.
  ///
  /// With shuffle on the row and the loaded position differ, so the source is
  /// inserted before the track holding that row and the custom shuffle order
  /// moves it to the same row of the playing order.
  Future<Result<void>> _insertTrack(Track track, int row) async {
    final length = _queue.length;
    final at = row < 0 ? 0 : (row > length ? length : row);
    final effective = _player.effectiveIndices;
    final int sequenceIndex;
    if (at == length) {
      sequenceIndex = length;
    } else if (effective.length == length) {
      sequenceIndex = effective[at];
    } else {
      sequenceIndex = at;
    }
    final previous = _queue;
    final inserted = List<Track>.of(_queue)..insert(sequenceIndex, track);
    _queue = List.unmodifiable(inserted);
    final result = await _guard(
      () => handler.insertTrack(
        track,
        sequenceIndex: sequenceIndex,
        effectiveIndex: at,
      ),
    );
    if (result.isErr) _queue = previous;
    return result;
  }

  @override
  Future<Result<void>> reorderQueue(int oldIndex, int newIndex) {
    final operation = _queueOp.then((_) => _reorderQueue(oldIndex, newIndex));
    _queueOp = operation.then<void>((_) {}, onError: (_) {});
    return operation;
  }

  Future<Result<void>> _reorderQueue(int oldIndex, int newIndex) async {
    final length = _queue.length;
    if (oldIndex < 0 || oldIndex >= length) {
      return const Err(Failure.unknown(message: 'Queue index out of range'));
    }
    if (newIndex < 0 || newIndex >= length) {
      return const Err(Failure.unknown(message: 'Queue index out of range'));
    }
    if (oldIndex == newIndex) return const Ok<void>(null);
    if (_player.shuffleModeEnabled) {
      final effective = _player.effectiveIndices;
      // The sheet paints the effective order; until a load finishes syncing it
      // paints the loaded order, where a permutation move would hit the wrong
      // track. Dropping the row is safer than moving another one.
      if (effective.length != length) return const Ok<void>(null);
      // The loaded sequence stays put: only the shuffle permutation changes,
      // so playback keeps its place and disabling shuffle still returns to the
      // order the listener built.
      return await _guard(
        () => handler.moveQueueRow(effective[oldIndex], newIndex),
      );
    }
    final previous = _queue;
    final reordered = List<Track>.of(_queue);
    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    _queue = List.unmodifiable(reordered);
    final result = await _guard(
      () => handler.moveQueueItem(oldIndex, newIndex),
    );
    if (result.isErr) _queue = previous;
    return result;
  }

  @override
  Future<Result<void>> play() => _guard(handler.play);

  @override
  Future<Result<void>> pause() => _guard(handler.pause);

  @override
  Future<Result<void>> seek(Duration position) =>
      _guard(() => handler.seek(position));

  @override
  Future<Result<void>> stop() => _guard(handler.stop);

  @override
  Future<Result<void>> skipNext() => _guard(handler.skipToNext);

  /// Jumps to the row at [index] of the queue the sheet paints.
  ///
  /// The row index is a position in the effective order, which only matches
  /// the player sequence when shuffle is off; the mapping goes through the
  /// player's own permutation.
  @override
  Future<Result<void>> skipToQueueItem(int index) async {
    final effective = _player.effectiveIndices;
    if (index < 0 || index >= effective.length) {
      return const Err(Failure.unknown(message: 'Queue index out of range'));
    }
    return await _guard(() => handler.skipToQueueItem(effective[index]));
  }

  @override
  Future<Result<void>> skipPrevious() => _guard(handler.skipToPrevious);

  /// Enables or disables shuffle, delegating the order to just_audio.
  ///
  /// The player keeps the loaded sequence untouched and applies a permutation
  /// on top, so the queue sheet can paint the effective order while disabling
  /// shuffle returns to the original one without reloading or switching track.
  @override
  Future<Result<void>> setShuffle(bool enabled) async {
    final result = await _guard(
      () => handler.setShuffleMode(
        enabled ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
      ),
    );
    if (result.isErr || !enabled) return result;
    // The current track leads the new random order, so the first row of the
    // sheet is the track that is playing.
    return await _reshuffleAroundCurrent();
  }

  /// Reshuffles the player order with the current track first.
  ///
  /// Backends that do not follow just_audio's order keep the permutation the
  /// load generated; there is nothing better to show for them.
  Future<Result<void>> _reshuffleAroundCurrent() async {
    if (!supportsShuffleOrder) return const Ok<void>(null);
    return await _guard(_player.shuffle);
  }

  @override
  Future<Result<void>> setRepeatMode(RepeatMode mode) => _guard(
    () => handler.setRepeatMode(switch (mode) {
      RepeatMode.off => AudioServiceRepeatMode.none,
      RepeatMode.all => AudioServiceRepeatMode.all,
      RepeatMode.one => AudioServiceRepeatMode.one,
    }),
  );

  /// Sets the speed, clamped into the range both platforms support.
  ///
  /// On Linux just_audio routes this to media_kit's `setRate`, so the shared
  /// implementation covers both backends. just_audio has no platform player
  /// until a source is loaded, so the value is kept and [applyStoredRate]
  /// pushes it once the queue is ready.
  @override
  Future<Result<void>> setSpeed(double speed) {
    _playbackSpeed = PlaybackRate.clamp(speed);
    return _guard(applyStoredRate);
  }

  /// Sets the pitch factor, clamped into the range both platforms support.
  ///
  /// Linux applies it only when `JustAudioMediaKit.pitch` is enabled; changing
  /// it there also rewrites mpv's audio filter chain, which drops the
  /// equalizer curve.
  @override
  Future<Result<void>> setPitch(double pitch) {
    _playbackPitch = PlaybackRate.clamp(pitch);
    return _guard(applyStoredRate);
  }

  /// Speed the settings expect, kept even before a source is loaded.
  double get playbackSpeed => _playbackSpeed;
  double _playbackSpeed = PlaybackRate.normal;

  /// Pitch the settings expect, kept even before a source is loaded.
  double get playbackPitch => _playbackPitch;
  double _playbackPitch = PlaybackRate.normal;

  /// Speed last pushed to the player, so it is not sent twice for nothing.
  double? _appliedSpeed;

  /// Pitch last pushed to the player, so it is not sent twice for nothing.
  double? _appliedPitch;

  /// Pushes [playbackSpeed] and [playbackPitch] to the player.
  ///
  /// A backend without a platform player yet keeps this a no-op; [loadQueue]
  /// calls it again once the player is active. Only values that changed reach
  /// the backend: on Linux every rate or pitch change rewrites mpv's audio
  /// filter chain, and calling it again would take the equalizer down with it.
  Future<void> applyStoredRate() async {
    if (!_platformActive) return;
    if (_appliedSpeed != _playbackSpeed) {
      await _player.setSpeed(_playbackSpeed);
      _appliedSpeed = _playbackSpeed;
    }
    if (_appliedPitch != _playbackPitch) {
      await _player.setPitch(_playbackPitch);
      _appliedPitch = _playbackPitch;
    }
  }

  @override
  Future<Result<void>> applyEqualizer({
    required bool enabled,
    required List<EqualizerGain> gains,
  }) {
    _equalizerEnabled = enabled;
    _equalizerGains = List.unmodifiable(gains);
    return _guard(applyStoredEqualizer);
  }

  /// Whether the equalizer is on, as last requested by the settings.
  bool get equalizerEnabled => _equalizerEnabled;
  var _equalizerEnabled = false;

  /// Curve the backend is expected to apply.
  List<EqualizerGain> get equalizerGains => _equalizerGains;
  var _equalizerGains = const <EqualizerGain>[];

  /// Pushes [equalizerEnabled] and [equalizerGains] to the backend.
  ///
  /// Android and Linux override it; a backend without equalizer support keeps
  /// this no-op, so the settings still save and load there.
  Future<void> applyStoredEqualizer() async {}

  /// The host lists the connected outputs; the system still routes the sound.
  @override
  AudioOutputMode get audioOutputMode => audioRoute.available
      ? AudioOutputMode.systemManaged
      : AudioOutputMode.unsupported;

  @override
  Future<Result<List<AudioOutput>>> audioOutputs() async {
    if (!audioRoute.available) return const Ok<List<AudioOutput>>([]);
    final outputs = await audioRoute.outputs();
    if (outputs == null) {
      return const Err(
        Failure.unknown(message: 'The host could not list the audio outputs'),
      );
    }
    return Ok([
      for (final output in outputs)
        AudioOutput(
          id: output.id,
          name: output.name,
          kind: _outputKind(output.type),
          current: output.active,
        ),
    ]);
  }

  @override
  Future<Result<void>> setAudioOutput(String outputId) async => const Err(
    Failure.unknown(message: 'The system chooses the audio output here'),
  );

  static AudioOutputKind _outputKind(HostAudioOutputType type) {
    return switch (type) {
      HostAudioOutputType.speaker => AudioOutputKind.speaker,
      HostAudioOutputType.headphones => AudioOutputKind.headphones,
      HostAudioOutputType.bluetooth => AudioOutputKind.bluetooth,
      HostAudioOutputType.usb => AudioOutputKind.usb,
      HostAudioOutputType.other => AudioOutputKind.other,
    };
  }

  @override
  Future<void> dispose() async {
    await _equalizerWatch.cancel();
    await handler.dispose();
  }

  PlaybackState _snapshot(PlayerState state) {
    final originalIndex = _player.currentIndex;
    final effective = _player.effectiveIndices;
    // The sequence and the loaded queue are swapped together; if they do not
    // line up yet the load is still in flight, so the loaded order is shown
    // until the player catches up.
    final aligned = effective.length == _queue.length;
    final queue = aligned
        ? [for (final index in effective) _queue[index]]
        : _queue;
    final effectiveIndex = originalIndex == null
        ? null
        : effective.indexOf(originalIndex);
    final track = _trackAt(originalIndex);
    return PlaybackState(
      playing: state.playing,
      processingState: _processingState(state.processingState),
      position: _player.position,
      buffered: _player.bufferedPosition,
      speed: _player.speed,
      shuffle: _player.shuffleModeEnabled,
      repeatMode: switch (_player.loopMode) {
        LoopMode.off => RepeatMode.off,
        LoopMode.all => RepeatMode.all,
        LoopMode.one => RepeatMode.one,
      },
      queueIndex: effectiveIndex == null || effectiveIndex < 0
          ? null
          : effectiveIndex,
      queueLength: queue.isEmpty ? null : queue.length,
      queue: queue,
      originalQueue: _queue,
      originalIndex: originalIndex,
      duration: _player.duration ?? track?.duration,
      track: track,
    );
  }

  Track? _trackAt(int? index) {
    if (index == null || index < 0 || index >= _queue.length) return null;
    return _queue[index];
  }

  Future<Result<void>> _guard(Future<void> Function() action) async {
    try {
      await action();
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.unknown(
          message: 'Playback command failed',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  PlaybackProcessingState _processingState(ProcessingState state) {
    return switch (state) {
      ProcessingState.idle => PlaybackProcessingState.idle,
      ProcessingState.loading => PlaybackProcessingState.loading,
      ProcessingState.buffering => PlaybackProcessingState.buffering,
      ProcessingState.ready => PlaybackProcessingState.ready,
      ProcessingState.completed => PlaybackProcessingState.completed,
    };
  }
}
