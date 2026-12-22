import 'dart:typed_data';

import 'package:alloy/features/share/domain/share_audio_format.dart';
import 'package:alloy/features/share/domain/share_video_renderer.dart';

/// [ShareVideoRenderer] for platforms without a video encoder.
///
/// Linux keeps the PNG and the audio segment apart: there is no share sheet
/// there and the exported files are meant to be saved, not encoded.
final class UnavailableShareVideoRenderer implements ShareVideoRenderer {
  /// Creates the renderer.
  const new();

  @override
  bool get supported => false;

  @override
  Future<Uint8List> renderMp4({
    required Future<Uint8List> Function(Duration time) frame,
    required int width,
    required int height,
    required Duration duration,
    Uint8List? audioBytes,
    ShareAudioFormat? audioFormat,
  }) async {
    throw UnsupportedError('Video encoding is not available on this platform');
  }
}
