/// Lets the caller stop a waveform decode that is already running.
///
/// The extractor checks it between the costly steps, and the host decoder
/// polls it while it streams, so a request that is no longer the track being
/// played is dropped instead of finishing its work.
final class WaveformCancelToken {
  /// Creates a token that no one has cancelled yet.
  new();

  var _cancelled = false;

  /// Called once when [cancel] runs, so the running decode can be stopped.
  void Function()? onCancel;

  /// Whether [cancel] was called.
  bool get isCancelled => _cancelled;

  /// Asks the running request to stop before its next step.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    onCancel?.call();
  }
}
