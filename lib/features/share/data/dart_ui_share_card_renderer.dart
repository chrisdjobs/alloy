import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:alloy/core/logger.dart';
import 'package:alloy/features/share/data/share_card_painter.dart';
import 'package:alloy/features/share/domain/share_card_data.dart';
import 'package:alloy/features/share/domain/share_card_renderer.dart';

/// [ShareCardRenderer] backed by `dart:ui` and Flutter's text layout.
///
/// Text uses the fonts bundled with the app, so the exported card looks like
/// the rest of the UI. Decoding, rasterizing and PNG encoding run in the
/// engine; the UI isolate only records the drawing commands.
final class DartUiShareCardRenderer implements ShareCardRenderer {
  /// Creates the renderer.
  const new();

  @override
  Future<Uint8List> renderPng(
    ShareCardData data, {
    required int width,
    required int height,
  }) async {
    if (width <= 0 || height <= 0) {
      throw ArgumentError.value('$width x $height', 'size', 'Not positive');
    }
    final cover = await _decode(data.coverBytes);
    final backdrop = await _decode(data.backdropBytes);
    final recorder = ui.PictureRecorder();
    try {
      final canvas = ui.Canvas(recorder);
      ShareCardPainter(
        canvas: canvas,
        size: ui.Size(width.toDouble(), height.toDouble()),
        data: data,
        cover: cover,
        backdrop: backdrop,
      ).paint();
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(width, height);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          if (bytes == null) {
            throw StateError('The share card could not be encoded');
          }
          return bytes.buffer.asUint8List(
            bytes.offsetInBytes,
            bytes.lengthInBytes,
          );
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      cover?.dispose();
      backdrop?.dispose();
    }
  }

  Future<ui.Image?> _decode(Uint8List? bytes) async {
    if (bytes == null || bytes.isEmpty) return null;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final frame = await codec.getNextFrame();
        return frame.image;
      } finally {
        codec.dispose();
      }
    } on Exception catch (error) {
      Logger.warning('Could not decode share artwork: $error');
      return null;
    }
  }
}
