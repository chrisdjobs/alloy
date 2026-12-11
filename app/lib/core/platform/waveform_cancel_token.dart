/// Lets the caller stop a waveform decode that is already running.
///
/// The extractor checks it between the costly steps, so a request that is no
/// longer the track being played is dropped instead of finishing its work.
final class WaveformCancelToken {
  /// Creates a token that no one has cancelled yet.
  new();

  var _cancelled = false;

  /// Whether [cancel] was called.
  bool get isCancelled => _cancelled;

  /// Asks the running request to stop before its next step.
  void cancel() => _cancelled = true;
}
