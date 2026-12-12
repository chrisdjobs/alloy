import 'dart:typed_data';

import 'package:alloy/features/share/domain/share_card_data.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';

/// Draws a [ShareCardData] as an image.
///
/// The preview, the exported file and the video frames use the same
/// implementation, so what the listener sees on screen is exactly what leaves
/// the app.
abstract interface class ShareCardRenderer {
  /// Renders [data] as an encoded PNG of [width] by [height] pixels.
  Future<Uint8List> renderPng(
    ShareCardData data, {
    required int width,
    required int height,
  });

  /// Renders [data] as raw RGBA bytes of [width] by [height] pixels.
  ///
  /// The video encoder takes whole frames in this format, so a share does not
  /// pay a PNG encode and decode per frame.
  Future<Uint8List> renderRgba(
    ShareCardData data, {
    required int width,
    required int height,
  });

  /// Renders the frame of the on-screen preview.
  ///
  /// The background is the card without lyrics, so the screen can draw the
  /// lines as live text and follow the clip without rasterizing the card
  /// again. It uses the same layout as [renderPng].
  Future<ShareCardPreview> renderPreview(
    ShareCardData data, {
    required int width,
    required int height,
  });
}
