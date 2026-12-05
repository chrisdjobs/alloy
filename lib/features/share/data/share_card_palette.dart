import 'package:alloy/features/share/domain/share_style.dart';
import 'package:flutter/painting.dart';

/// Colors a share card derives from the cover of its track.
final class SharePalette {
  /// Creates a palette with explicit stops.
  const new({
    required this.top,
    required this.bottom,
    required this.glow,
    required this.accent,
  });

  /// Builds the palette of [style] from the dominant cover color.
  ///
  /// [backdropColorArgb] already arrives darkened for text contrast; the
  /// vivid variant raises its saturation and lightness again on purpose.
  factory of(ShareStyle style, int? backdropColorArgb) {
    final base = HSLColor.fromColor(Color(backdropColorArgb ?? 0xFFFFB300));

    Color shade(double saturation, double lightness) {
      return base
          .withSaturation(saturation.clamp(0, 1))
          .withLightness(lightness.clamp(0, 1))
          .toColor();
    }

    return switch (style) {
      ShareStyle.vivid => SharePalette(
        top: shade(0.72, 0.3),
        bottom: shade(0.62, 0.05),
        glow: shade(0.9, 0.5),
        accent: shade(0.85, 0.62),
      ),
      ShareStyle.muted => SharePalette(
        top: shade(0.16, 0.22),
        bottom: shade(0.1, 0.04),
        glow: shade(0.2, 0.38),
        accent: shade(0.25, 0.55),
      ),
      ShareStyle.dark => SharePalette(
        top: const Color(0xFF1B181D),
        bottom: const Color(0xFF070607),
        glow: shade(0.6, 0.35),
        accent: shade(0.7, 0.55),
      ),
      ShareStyle.cover => SharePalette(
        top: const Color(0xFF141216),
        bottom: const Color(0xFF060506),
        glow: shade(0.6, 0.35),
        accent: shade(0.7, 0.55),
      ),
      ShareStyle.dusk => const SharePalette(
        top: Color(0xFF2B1B63),
        bottom: Color(0xFF06040D),
        glow: Color(0xFF6C4BFF),
        accent: Color(0xFF9B86FF),
      ),
    };
  }

  /// Gradient stop at the top of the card.
  final Color top;

  /// Gradient stop at the bottom of the card.
  final Color bottom;

  /// Color of the halo behind the cover.
  final Color glow;

  /// Accent used by the waveform and the wordmark dot.
  final Color accent;
}
