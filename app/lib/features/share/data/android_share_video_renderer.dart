import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/temp_file_writer.dart';
import 'package:alloy/features/share/domain/share_video_renderer.dart';
import 'package:audio_decoder/audio_decoder.dart';
import 'package:flutter_quick_video_encoder/flutter_quick_video_encoder.dart';

/// [ShareVideoRenderer] backed by the Android hardware encoder.
///
/// `MediaCodec` muxes the static card and the audio segment into one MP4; no
/// FFmpeg binary travels with the app. The card does not move, so a low frame
/// rate keeps the encode short while leaving a normal video for stories and
/// feeds.
final class AndroidShareVideoRenderer implements ShareVideoRenderer {
  /// Creates the renderer.
  ///
  /// [tempFiles] reserves the file the native muxer writes before its bytes
  /// are read back into memory and the file is removed.
  const new({required this.tempFiles});

  /// Temporary file the encoder writes.
  final TempFileWriter tempFiles;

  /// Frames per second of the exported video.
  static const int fps = 5;

  /// Video bitrate of the 1080p card.
  static const int videoBitrate = 6_000_000;

  /// Audio bitrate of the AAC track.
  static const int audioBitrate = 128_000;

  /// Channels of the AAC track.
  static const int audioChannels = 2;

  /// Sample rate of the AAC track.
  static const int sampleRate = 44100;

  /// Bytes one video frame's worth of 16-bit PCM takes.
  static int get _bytesPerFrame => sampleRate * audioChannels * 2 ~/ fps;

  @override
  bool get supported => true;

  @override
  Future<Uint8List> renderMp4({
    required Uint8List imageBytes,
    required int width,
    required int height,
    required Duration duration,
    Uint8List? audioBytes,
  }) async {
    if (width <= 0 || height <= 0) {
      throw ArgumentError.value('$width x $height', 'size', 'Not positive');
    }
    if (width.isOdd || height.isOdd) {
      throw ArgumentError.value('$width x $height', 'size', 'Must be even');
    }
    if (duration <= Duration.zero) {
      throw ArgumentError.value(duration, 'duration', 'Not positive');
    }

    final frames = (duration.inMilliseconds * fps / 1000).ceil();
    final frameCount = frames < 1 ? 1 : frames;
    final rgba = await _rgba(imageBytes, width: width, height: height);
    final pcm = await _pcm(audioBytes, length: frameCount * _bytesPerFrame);
    final path = await tempFiles.reserve(name: _name());
    try {
      await FlutterQuickVideoEncoder.setup(
        width: width,
        height: height,
        fps: fps,
        videoBitrate: videoBitrate,
        profileLevel: ProfileLevel.any,
        audioChannels: audioChannels,
        audioBitrate: audioBitrate,
        sampleRate: sampleRate,
        filepath: path,
      );
      for (var index = 0; index < frameCount; index++) {
        await FlutterQuickVideoEncoder.appendVideoFrame(rgba);
        final from = index * _bytesPerFrame;
        await FlutterQuickVideoEncoder.appendAudioFrame(
          Uint8List.sublistView(pcm, from, from + _bytesPerFrame),
        );
      }
      await FlutterQuickVideoEncoder.finish();
      final bytes = await tempFiles.readAndDelete(path);
      if (bytes == null) {
        throw StateError('The share video could not be read');
      }
      return bytes;
    } finally {
      await tempFiles.delete(path);
    }
  }

  /// Decodes the card PNG to the RGBA buffer the encoder expects.
  Future<Uint8List> _rgba(
    Uint8List png, {
    required int width,
    required int height,
  }) async {
    final codec = await ui.instantiateImageCodec(
      png,
      targetWidth: width,
      targetHeight: height,
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final data = await frame.image.toByteData();
        if (data == null) {
          throw StateError('The share card could not be rasterized');
        }
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        if (bytes.length != width * height * 4) {
          throw StateError('Unexpected share card size: ${bytes.length}');
        }
        return bytes;
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  /// Decodes [audioBytes] into exactly [length] bytes of little-endian PCM.
  ///
  /// The native decoder resamples to the encoder format. A missing or damaged
  /// segment falls back to silence, so the video still plays.
  Future<Uint8List> _pcm(Uint8List? audioBytes, {required int length}) async {
    if (audioBytes == null || audioBytes.isEmpty) return Uint8List(length);
    try {
      final decoded = await AudioDecoder.convertToWavBytes(
        audioBytes,
        formatHint: 'mp3',
        sampleRate: sampleRate,
        channels: audioChannels,
        includeHeader: false,
      );
      if (decoded.length == length) return decoded;
      final pcm = Uint8List(length)
        ..setRange(
          0,
          decoded.length < length ? decoded.length : length,
          decoded,
        );
      return pcm;
    } on Exception catch (error) {
      Logger.warning('Could not decode the share audio: $error');
      return Uint8List(length);
    }
  }

  String _name() => 'alloy-share-${DateTime.now().microsecondsSinceEpoch}.mp4';
}
