/// Records what the player does with tracks in the library history.
///
/// Starts and completions are written as they happen; a play is only written
/// once a track has been listened to for [playCountThreshold], so skipping
/// around never inflates the counts.
abstract interface class PlayRecorder {
  /// Records one play of [trackId].
  Future<void> recordPlay(String trackId);

  /// Records that [trackId] started sounding.
  ///
  /// Written once the engine is actually playing the track, so a restored
  /// session that sits paused never counts as started.
  Future<void> recordStart(String trackId);

  /// Records that [trackId] reached its end.
  Future<void> recordComplete(String trackId);
}

/// Listening time a track needs before it counts as a play.
const Duration playCountThreshold = Duration(seconds: 30);

/// Position jump that counts as a seek and restarts the listening counter.
///
/// Normal position updates advance well under this; anything above is the
/// listener moving inside the track, which must not count as listening.
const Duration playSeekTolerance = Duration(seconds: 2);

/// Distance to the end of the track that counts as finishing it.
///
/// Position updates land a fraction of a second short of the duration, so the
/// last event of a track that played to the end still needs to count.
const Duration playCompletionTolerance = Duration(milliseconds: 500);

/// [PlayRecorder] that drops every play.
///
/// The default before bootstrap wires the library, so tests and previews keep
/// working without a database.
final class NoopPlayRecorder implements PlayRecorder {
  /// Creates the no-op recorder.
  const new();

  @override
  Future<void> recordPlay(String trackId) async {}

  @override
  Future<void> recordStart(String trackId) async {}

  @override
  Future<void> recordComplete(String trackId) async {}
}
