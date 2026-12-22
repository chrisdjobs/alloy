import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Lightness added to the cover accent before painting its glow.
const double _coverGlowLightnessLift = 0.08;

/// Saturation added to the cover accent before painting its glow.
const double _coverGlowSaturationLift = 0.06;

/// Hue rotation of the secondary wash, matching the preset's two-tone look.
const double _coverGlowHueShift = 32;

/// How far the highlight layer mixes the lifted accent towards white.
const double _coverGlowHighlightMix = 0.18;

/// Gradients generated in code from the current accent color.
abstract final class AppGradients {
  /// Diagonal accent gradient with lighter and darker stops derived from
  /// [accent].
  static LinearGradient accent(Color accent) {
    final hsl = HSLColor.fromColor(accent);

    Color shift(double delta) =>
        hsl.withLightness((hsl.lightness + delta).clamp(0.0, 1.0)).toColor();

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [shift(0.14), accent, shift(-0.14)],
      stops: const [0, 0.5, 1],
    );
  }

  /// Vertical fade from a cover-derived [color] into the [base] background.
  ///
  /// [color] is expected to be already darkened enough for readable text
  /// (`AppColors.minCoverTextContrast`); this helper only shapes the gradient.
  static LinearGradient coverFade(
    Color color, {
    Color base = AppColors.background,
  }) {
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [color, base],
    );
  }

  /// Home header glow derived from a cover [color].
  ///
  /// Mirrors the preset's layered wash (strong layer on the left, softer one
  /// on the right in a nearby hue) but lifts the accent and adds a soft
  /// highlight, so the cover glow reads bright on the dark page.
  static List<RadialGradient> coverGlow(Color color) {
    final hsl = HSLColor.fromColor(color);
    final liftedHsl = hsl
        .withLightness(
          (hsl.lightness + _coverGlowLightnessLift).clamp(0.0, 1.0),
        )
        .withSaturation(
          (hsl.saturation + _coverGlowSaturationLift).clamp(0.0, 1.0),
        );
    final lifted = liftedHsl.toColor();
    final shifted = liftedHsl
        .withHue((hsl.hue + _coverGlowHueShift) % 360)
        .toColor();
    final highlight = Color.lerp(
      lifted,
      const Color(0xFFFFFFFF),
      _coverGlowHighlightMix,
    )!;

    return [
      RadialGradient(
        center: const Alignment(-0.4, -0.58),
        radius: 1.12,
        colors: [
          lifted.withValues(alpha: 0.66),
          lifted.withValues(alpha: 0.26),
          lifted.withValues(alpha: 0),
        ],
        stops: const [0, 0.5, 1],
      ),
      RadialGradient(
        center: const Alignment(0.65, -0.26),
        radius: 0.66,
        colors: [
          shifted.withValues(alpha: 0.38),
          shifted.withValues(alpha: 0.16),
          shifted.withValues(alpha: 0),
        ],
        stops: const [0, 0.6, 1],
      ),
      RadialGradient(
        center: const Alignment(-0.4, -0.58),
        radius: 0.42,
        colors: [
          highlight.withValues(alpha: 0.36),
          highlight.withValues(alpha: 0.12),
          highlight.withValues(alpha: 0),
        ],
        stops: const [0, 0.55, 1],
      ),
    ];
  }
}
