/// One band target of the playback equalizer.
final class EqualizerGain {
  /// Creates a band target for [frequencyHz], lifted or cut by [gainDb].
  const new({required this.frequencyHz, required this.gainDb});

  /// Center frequency of the band, in hertz.
  final double frequencyHz;

  /// Gain applied around [frequencyHz], in decibels.
  ///
  /// Positive lifts the band, negative cuts it, zero leaves it untouched.
  final double gainDb;

  @override
  String toString() => 'EqualizerGain(${frequencyHz}Hz, ${gainDb}dB)';
}
