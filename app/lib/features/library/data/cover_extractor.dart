import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/shared/design/cover_colors.dart';
import 'package:image/image.dart' as img;
import 'package:material_color_utilities/hct/hct.dart';
import 'package:material_color_utilities/quantize/quantizer_celebi.dart';
import 'package:material_color_utilities/score/score.dart';

/// Artwork decoded once into the variants the UI needs.
final class ExtractedArtwork {
  /// Creates the extracted variants.
  const new({
    required this.small,
    required this.large,
    required this.backdrop,
    required this.backdropColorArgb,
    required this.accentColorArgb,
  });

  /// Encoded cover at [ArtworkPixels.small].
  final Uint8List small;

  /// Encoded cover at [ArtworkPixels.large].
  final Uint8List large;

  /// Encoded tiny blurred cover for backgrounds.
  final Uint8List backdrop;

  /// Dominant color darkened until text stays readable.
  final int backdropColorArgb;

  /// Cover-derived accent, lifted and saturated to read strong on the dark UI.
  final int accentColorArgb;
}

/// Decodes, resizes, blurs and color-extracts a cover away from the UI thread.
final class CoverExtractor {
  /// Creates the extractor.
  const new();

  /// Returns the display variants of [bytes], or null when it is not an image.
  Future<ExtractedArtwork?> extract(Uint8List bytes) {
    return Isolate.run(() => _extract(bytes));
  }
}

Future<ExtractedArtwork?> _extract(Uint8List bytes) async {
  final decoded = img.decodeImage(bytes);
  if (decoded == null || decoded.width <= 0 || decoded.height <= 0) return null;

  final side = math.min(decoded.width, decoded.height);
  final squareSize = math.min(side, ArtworkPixels.large);
  final square = img.copyResizeCropSquare(
    decoded,
    size: squareSize,
    interpolation: img.Interpolation.average,
  );

  final small = img.copyResize(
    square,
    width: ArtworkPixels.small,
    height: ArtworkPixels.small,
    interpolation: img.Interpolation.average,
  );
  final backdrop = img.gaussianBlur(
    img.copyResize(
      square,
      width: ArtworkPixels.backdrop,
      height: ArtworkPixels.backdrop,
      interpolation: img.Interpolation.average,
    ),
    radius: ArtworkPixels.backdropBlur,
  );

  final ranked = await _rankedColors(square);

  return ExtractedArtwork(
    small: img.encodeJpg(small, quality: 85),
    large: img.encodeJpg(square, quality: 85),
    backdrop: img.encodeJpg(backdrop, quality: 70),
    backdropColorArgb: CoverColors.backdropFor(ranked.first),
    accentColorArgb: _accentFor(ranked),
  );
}

/// Colors of [square] ranked by suitability, best first; never empty.
Future<List<int>> _rankedColors(img.Image square) async {
  final sample = img.copyResize(
    square,
    width: 32,
    height: 32,
    interpolation: img.Interpolation.average,
  );
  final pixels = <int>[
    for (final pixel in sample)
      (0xFF << 24) |
          (pixel.r.toInt() << 16) |
          (pixel.g.toInt() << 8) |
          pixel.b.toInt(),
  ];
  final quantized = await QuantizerCelebi().quantize(pixels, 32);
  final ranked = Score.score(
    quantized.colorToCount,
    filter: false,
    desired: 32,
  );
  return ranked.isEmpty ? [_average(pixels)] : ranked;
}

/// Picks a readable accent from the ranked cover colors.
///
/// Near-black neutrals are skipped, so a mostly black cover lends the color of
/// its lighter subjects instead of painting the accents black. The first
/// chromatic color wins; a cover with no hue at all (black and white art)
/// falls back to a crisp neutral. The hue of the cover is kept; its chroma is
/// lifted and only the tone moves into the band the dark UI needs, so a dark
/// cover color stays strong instead of turning pastel.
int _accentFor(List<int> ranked) {
  Hct? neutral;
  Hct? chromatic;

  for (final argb in ranked) {
    final hct = Hct.fromInt(argb);
    if (_isNearBlack(hct)) continue;
    neutral ??= hct;
    if (hct.chroma >= _minAccentChroma) {
      chromatic = hct;
      break;
    }
  }

  return chromatic == null
      ? _neutralAccent(neutral ?? Hct.fromInt(ranked.first))
      : _readableAccent(chromatic);
}

/// Whether [hct] is a dark color with no useful hue, such as a black backdrop.
bool _isNearBlack(Hct hct) =>
    hct.tone < _nearBlackTone && hct.chroma < _nearBlackChroma;

/// Whether [hue] belongs to the red-to-pink arc of the HCT wheel.
///
/// Those hues turn salmon or pastel when lifted high, while green, blue and
/// purple stay recognizable at the top of the general band.
bool _isWarmHue(double hue) => hue < _warmHueEnd || hue >= _warmHueStart;

/// Moves [hct] into the accent tone band and lifts its chroma, keeping the
/// hue.
///
/// Warm hues get their own, lower band so a cover red stays a strong red
/// instead of becoming a pale pink. Raising the tone of a dark cover color
/// while keeping its chroma turns it pastel, so the chroma is gained (with a
/// floor) and `Hct.from` clips it to what the sRGB gamut holds at that tone.
int _readableAccent(Hct hct) {
  final tone = _isWarmHue(hct.hue)
      ? hct.tone.clamp(_minWarmAccentTone, _maxWarmAccentTone)
      : hct.tone.clamp(_minAccentTone, _maxAccentTone);
  final chroma = math.max(
    hct.chroma * _accentChromaGain,
    _minLiftedAccentChroma,
  );
  return Hct.from(hct.hue, chroma, tone).toInt();
}

/// Lifts [hct] to a crisp near-white, the accent for art without a hue.
///
/// A tinted grey at the general band reads washed out (a weak beige instead
/// of a clean white), so black-and-white covers get a bright neutral.
int _neutralAccent(Hct hct) {
  return Hct.from(hct.hue, hct.chroma, _neutralAccentTone).toInt();
}

/// Tone below which a color without hue counts as black.
const _nearBlackTone = 12.0;

/// Chroma below which a dark color counts as having no hue.
const _nearBlackChroma = 6.0;

/// Chroma from which a cover color counts as the accent hue.
///
/// Tinted greys below it read muddy on the dark UI, so they fall back to the
/// neutral accent.
const _minAccentChroma = 16.0;

/// Accent tone band for cool hues: light enough to read on the dark UI,
/// dark enough that the lifted chroma reads as a strong color.
const _minAccentTone = 58.0;
const _maxAccentTone = 68.0;

/// Gain applied to a cover color's chroma before it becomes the accent.
const _accentChromaGain = 2.2;

/// Lowest chroma of the lifted accent; keeps muted cover tints visible.
const _minLiftedAccentChroma = 56.0;

/// Accent tone band for warm hues; above it reds read as salmon and pink.
const _minWarmAccentTone = 52.0;
const _maxWarmAccentTone = 62.0;

/// Crisp tone for the neutral accent of a cover without hue.
const _neutralAccentTone = 92.0;

/// Warm red-to-pink arc of the HCT wheel, wrapping around 0.
const _warmHueStart = 330.0;
const _warmHueEnd = 60.0;

int _average(List<int> pixels) {
  var red = 0;
  var green = 0;
  var blue = 0;
  for (final pixel in pixels) {
    red += (pixel >> 16) & 0xFF;
    green += (pixel >> 8) & 0xFF;
    blue += pixel & 0xFF;
  }
  final count = math.max(pixels.length, 1);
  return 0xFF000000 |
      ((red ~/ count) << 16) |
      ((green ~/ count) << 8) |
      (blue ~/ count);
}
