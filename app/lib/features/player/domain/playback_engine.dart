import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/domain/equalizer_gain.dart';
import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/player/domain/playback_state.dart';

/// Resolves the URI the engine opens for [track].
typedef TrackUriResolver = Uri Function(Track track);

/// Plays a queue of tracks, hiding the platform backend.
///
/// Implementations live in `data/`; bootstrap picks one per platform.
abstract interface class PlaybackEngine {
  /// Snapshot of the player at the moment of reading.
  PlaybackState get currentState;

  /// Emits the current snapshot on subscribe, then every state change.
  Stream<PlaybackState> get stateStream;

  /// Emits the position about every 200 ms while playing.
  Stream<Duration> get positionStream;

  /// Emits the loaded track on subscribe and whenever it changes.
  Stream<Track?> get currentTrackStream;

  /// Loads [tracks] and positions the queue at [initialIndex].
  Future<Result<void>> loadQueue(List<Track> tracks, {int initialIndex = 0});

  /// Inserts [track] right after the one that is playing.
  ///
  /// The queue never holds the same track twice: when [track] is already
  /// queued it is moved right after the current one instead of being added
  /// again, and when it is already playing or already next nothing changes.
  /// The track is added or moved in place, so the current one keeps sounding
  /// and a shuffled queue keeps its order. With an empty queue [track] is
  /// loaded alone, without starting playback.
  Future<Result<void>> insertAfterCurrent(Track track);

  /// Appends [track] to the end of the queue unless it is already queued.
  ///
  /// With an empty queue [track] is loaded alone, without starting playback.
  Future<Result<void>> appendToQueue(Track track);

  /// Moves the queue item at [oldIndex] to [newIndex] without reloading.
  Future<Result<void>> reorderQueue(int oldIndex, int newIndex);

  /// Starts or resumes playback.
  Future<Result<void>> play();

  /// Pauses playback.
  Future<Result<void>> pause();

  /// Seeks to [position] inside the current track.
  Future<Result<void>> seek(Duration position);

  /// Stops playback and releases the current source.
  Future<Result<void>> stop();

  /// Skips to the next track in the queue.
  Future<Result<void>> skipNext();

  /// Jumps to the queue item at [index] without changing play/pause.
  Future<Result<void>> skipToQueueItem(int index);

  /// Skips to the previous track in the queue.
  Future<Result<void>> skipPrevious();

  /// Enables or disables shuffle for the current queue.
  Future<Result<void>> setShuffle(bool enabled);

  /// Sets how playback continues after the current track.
  Future<Result<void>> setRepeatMode(RepeatMode mode);

  /// Sets the playback speed.
  ///
  /// `1` is normal speed; values outside [PlaybackRate.min]..[PlaybackRate.max]
  /// are clamped by the engine.
  Future<Result<void>> setSpeed(double speed);

  /// Sets the pitch factor.
  ///
  /// `1` keeps the original key; values outside [PlaybackRate.min]..
  /// [PlaybackRate.max] are clamped by the engine.
  Future<Result<void>> setPitch(double pitch);

  /// Shapes the output with [gains], or bypasses the equalizer when [enabled]
  /// is false.
  ///
  /// Backends that cannot equalize accept the call and leave the sound alone.
  Future<Result<void>> applyEqualizer({
    required bool enabled,
    required List<EqualizerGain> gains,
  });

  /// How the backend exposes where the sound comes out.
  AudioOutputMode get audioOutputMode;

  /// Outputs available right now, with the current one flagged.
  ///
  /// Empty when the backend cannot list them.
  Future<Result<List<AudioOutput>>> audioOutputs();

  /// Sends the sound to the output with [outputId].
  ///
  /// Backends in [AudioOutputMode.systemManaged] or
  /// [AudioOutputMode.unsupported] do not control the route and refuse.
  Future<Result<void>> setAudioOutput(String outputId);

  /// Releases the platform player.
  Future<void> dispose();
}
