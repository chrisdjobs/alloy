import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:alloy/core/logger.dart';
import 'package:alloy/features/share/data/share_card_painter.dart';
import 'package:alloy/features/share/domain/share_card_data.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';
import 'package:alloy/features/share/domain/share_card_renderer.dart';

/// [ShareCardRenderer] backed by `dart:ui` and Flutter's text layout.
///
/// Text uses the fonts bundled with the app, so the exported card looks like
/// the rest of the UI. Decoding, rasterizing and encoding run in the engine;
/// the UI isolate only records the drawing commands.
///
/// `dart:ui` only accepts UI work on the root isolate ("UI actions are only
/// available on root isolate"), so this cannot move to an isolate like the
/// cover pipeline. Callers rasterize once per distinct frame and reuse the
/// bytes; see `ShareServiceImpl` and the video renderer.
final class DartUiShareCardRenderer implements ShareCardRenderer {
  /// Creates the renderer.
  const new();

  @override
  Future<Uint8List> renderPng(
    ShareCardData data, {
    required int width,
    required int height,
  }) async {
    _checkSize(width, height);
    final cover = await _decode(data.coverBytes);
    final backdrop = await _decode(data.backdropBytes);
    try {
      return await _encode(
        width: width,
        height: height,
        format: ui.ImageByteFormat.png,
        paint: (canvas) =>
            _painter(canvas, data, width, height, cover, backdrop).paint(),
      );
    } finally {
      cover?.dispose();
      backdrop?.dispose();
    }
  }

  @override
  Future<Uint8List> renderRgba(
    ShareCardData data, {
    required int width,
    required int height,
  }) async {
    _checkSize(width, height);
    final cover = await _decode(data.coverBytes);
    final backdrop = await _decode(data.backdropBytes);
    try {
      return await _encode(
        width: width,
        height: height,
        format: ui.ImageByteFormat.rawRgba,
        paint: (canvas) =>
            _painter(canvas, data, width, height, cover, backdrop).paint(),
      );
    } finally {
      cover?.dispose();
      backdrop?.dispose();
    }
  }

  @override
  Future<ShareCardPreview> renderPreview(
    ShareCardData data, {
    required int width,
    required int height,
  }) async {
    _checkSize(width, height);
    final cover = await _decode(data.coverBytes);
    final backdrop = await _decode(data.backdropBytes);
    try {
      final painter = _painter(
        ui.Canvas(ui.PictureRecorder()),
        data,
        width,
        height,
        cover,
        backdrop,
      );
      final background = await _encode(
        width: width,
        height: height,
        format: ui.ImageByteFormat.png,
        paint: (canvas) => _painter(
          canvas,
          data,
          width,
          height,
          cover,
          backdrop,
        ).paint(withLyrics: false),
      );
      return ShareCardPreview(
        background: background,
        accentArgb: painter.accentArgb,
      );
    } finally {
      cover?.dispose();
      backdrop?.dispose();
    }
  }

  ShareCardPainter _painter(
    ui.Canvas canvas,
    ShareCardData data,
    int width,
    int height,
    ui.Image? cover,
    ui.Image? backdrop,
  ) {
    return ShareCardPainter(
      canvas: canvas,
      size: ui.Size(width.toDouble(), height.toDouble()),
      data: data,
      cover: cover,
      backdrop: backdrop,
    );
  }

  Future<Uint8List> _encode({
    required int width,
    required int height,
    required ui.ImageByteFormat format,
    required void Function(ui.Canvas canvas) paint,
  }) async {
    final recorder = ui.PictureRecorder();
    paint(ui.Canvas(recorder));
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(width, height);
      try {
        final bytes = await image.toByteData(format: format);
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
  }

  void _checkSize(int width, int height) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError.value('$width x $height', 'size', 'Not positive');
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
