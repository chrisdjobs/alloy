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

  /// Cover-derived accent, lifted to a tone that reads on the dark UI.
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
/// falls back to its best neutral. Either way the tone is lifted into the range
/// the dark UI needs, keeping the hue and chroma of the cover.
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

  return _readableAccent(chromatic ?? neutral ?? Hct.fromInt(ranked.first));
}

/// Whether [hct] is a dark color with no useful hue, such as a black backdrop.
bool _isNearBlack(Hct hct) =>
    hct.tone < _nearBlackTone && hct.chroma < _nearBlackChroma;

/// Moves [hct] into the accent tone band without touching its hue.
int _readableAccent(Hct hct) {
  final tone = hct.tone.clamp(_minAccentTone, _maxAccentTone);
  return Hct.from(hct.hue, hct.chroma, tone).toInt();
}

/// Tone below which a color without hue counts as black.
const _nearBlackTone = 12.0;

/// Chroma below which a dark color counts as having no hue.
const _nearBlackChroma = 6.0;

/// Chroma from which a cover color counts as the accent hue.
const _minAccentChroma = 8.0;

/// Accent tone band: the app's own accent sits around tone 80 of 100.
const _minAccentTone = 80.0;
const _maxAccentTone = 90.0;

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
