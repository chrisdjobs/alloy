/// Presets the equalizer offers.
///
/// The standard set every player ships; [custom] is not a curve of its own but
/// the state a preset turns into once the user moves a band by hand.
enum EqualizerPreset {
  /// Balanced curve, all bands at zero.
  normal,

  /// Low end lifted.
  bassBoost,

  /// High end lifted.
  trebleBoost,

  /// Punchy lows and highs.
  dance,

  /// Gentle mids and a soft top.
  classical,

  /// Strong lows with recessed mids.
  rock,

  /// Forward mids with rolled-off extremes.
  pop,

  /// Warm mids with a lifted top.
  jazz,

  /// All bands at zero, the curve a reset leaves behind.
  flat,

  /// Curve the user moved by hand.
  custom,
}

/// Band layout the presets and the equalizer screen share.
abstract final class EqualizerBands {
  /// Center frequency of every band, in hertz, from the lowest to the highest.
  static const frequencies = <double>[60, 150, 400, 1000, 2400, 6000, 15000];

  /// Lowest gain a band can be set to, in decibels.
  static const minGainDb = -12.0;

  /// Highest gain a band can be set to, in decibels.
  static const maxGainDb = 12.0;

  /// Gains of a flat curve: no band is lifted or cut.
  static const flatGains = <double>[0, 0, 0, 0, 0, 0, 0];

  /// Whether [gainsDb] holds exactly one gain per band.
  static bool fits(List<double> gainsDb) =>
      gainsDb.length == frequencies.length;

  /// [gainDb] clamped into the range the bands accept.
  static double clampGain(double gainDb) => gainDb.clamp(minGainDb, maxGainDb);
}

/// Curve each preset applies.
extension EqualizerPresetCurves on EqualizerPreset {
  /// Gains of the preset in the order of [EqualizerBands.frequencies].
  ///
  /// [EqualizerPreset.custom] has no shape of its own, so it keeps [current].
  List<double> gainsDb({List<double> current = EqualizerBands.flatGains}) {
    return switch (this) {
      EqualizerPreset.normal ||
      EqualizerPreset.flat => EqualizerBands.flatGains,
      EqualizerPreset.bassBoost => const [6, 5, 4, 1.5, 0, 0, 0],
      EqualizerPreset.trebleBoost => const [0, 0, 0, 1.5, 4, 5, 6],
      EqualizerPreset.dance => const [5.5, 4, 1, 0, 2, 4, 5],
      EqualizerPreset.classical => const [4, 3, 2, 1, -1, -2, -3],
      EqualizerPreset.rock => const [5, 4, -1, -2, 0.5, 2.5, 4],
      EqualizerPreset.pop => const [-1, 2, 4, 4, 1, -1, -1],
      EqualizerPreset.jazz => const [3, 2, 1, 2, 3, 4, 3],
      EqualizerPreset.custom => current,
    };
  }
}
