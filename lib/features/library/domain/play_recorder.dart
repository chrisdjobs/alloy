/// Records counted plays in the library history.
///
/// The player only calls it once a track has been listened to for
/// [playCountThreshold], so skipping around never inflates the counts.
abstract interface class PlayRecorder {
  /// Records one play of [trackId].
  Future<void> recordPlay(String trackId);
}

/// Listening time a track needs before it counts as a play.
const Duration playCountThreshold = Duration(seconds: 30);

/// Position jump that counts as a seek and restarts the listening counter.
///
/// Normal position updates advance well under this; anything above is the
/// listener moving inside the track, which must not count as listening.
const Duration playSeekTolerance = Duration(seconds: 2);

/// [PlayRecorder] that drops every play.
///
/// The default before bootstrap wires the library, so tests and previews keep
/// working without a database.
final class NoopPlayRecorder implements PlayRecorder {
  /// Creates the no-op recorder.
  const new();

  @override
  Future<void> recordPlay(String trackId) async {}
}
