import 'dart:typed_data';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/native_audio_channel.dart';
import 'package:alloy/core/platform/temp_file_writer.dart';
import 'package:alloy/features/share/domain/share_video_renderer.dart';
import 'package:flutter_quick_video_encoder/flutter_quick_video_encoder.dart';

/// [ShareVideoRenderer] backed by the Android hardware encoder.
///
/// `MediaCodec` muxes the frames and the audio segment into one MP4; no
/// FFmpeg binary travels with the app. The card asks for a low frame rate, so
/// the encode stays short while leaving a normal video for stories and feeds.
final class AndroidShareVideoRenderer implements ShareVideoRenderer {
  /// Creates the renderer.
  ///
  /// [tempFiles] reserves the file the native muxer writes before its bytes
  /// are read back into memory and the file is removed. [decoder] turns the
  /// MP3 segment into the PCM the muxer expects.
  const new({required this.tempFiles, required this.decoder});

  /// Temporary file the encoder writes.
  final TempFileWriter tempFiles;

  /// Host decoder for the audio segment.
  final NativeAudioChannel decoder;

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
    required Future<Uint8List> Function(Duration time) frame,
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
    final frameBytes = width * height * 4;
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
        final time = Duration(microseconds: index * 1000000 ~/ fps);
        final rgba = await frame(time);
        if (rgba.length != frameBytes) {
          throw StateError('Unexpected share frame size: ${rgba.length}');
        }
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

  /// Decodes [audioBytes] into exactly [length] bytes of little-endian PCM.
  ///
  /// The host decoder resamples to the encoder format. A missing or damaged
  /// segment falls back to silence, so the video still plays.
  Future<Uint8List> _pcm(Uint8List? audioBytes, {required int length}) async {
    if (audioBytes == null || audioBytes.isEmpty) return Uint8List(length);
    try {
      final decoded = await decoder.decodePcm(
        inputData: audioBytes,
        formatHint: 'mp3',
        sampleRate: sampleRate,
        channels: audioChannels,
      );
      if (decoded == null) return Uint8List(length);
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
