/// Range the playback speed and pitch share.
///
/// Settings, the screens and the engines read the same bounds, so a stored
/// value can never reach a backend outside what both platforms accept.
abstract final class PlaybackRate {
  /// Slowest speed and lowest pitch.
  static const min = 0.5;

  /// Fastest speed and highest pitch.
  static const max = 2.0;

  /// Speed and pitch that leave the sound untouched.
  static const normal = 1.0;

  /// [value] clamped into [min]..[max].
  static double clamp(double value) => value.clamp(min, max);
}
