import 'dart:typed_data';

import 'package:alloy/features/share/domain/share_card_data.dart';

/// Draws a [ShareCardData] as an image.
///
/// The preview and the exported file use the same implementation, so what the
/// listener sees on screen is exactly what leaves the app.
abstract interface class ShareCardRenderer {
  /// Renders [data] as an encoded PNG of [width] by [height] pixels.
  Future<Uint8List> renderPng(
    ShareCardData data, {
    required int width,
    required int height,
  });
}
