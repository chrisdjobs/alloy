import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Audio analysis and decoding backed by the host.
///
/// Android decodes with MediaCodec and accumulates the energy windows while
/// the buffers stream, so a track is analysed in about one decode and never
/// through a temporary WAV. Linux shells out to the system `ffmpeg`; when it
/// is missing the seek bar keeps its plain progress line.
abstract interface class NativeAudioChannel {
  /// Normalized peaks (0.0–1.0) of [sampleCount] points for [filePath], or
  /// null when the file has no decodable audio track or the host cannot
  /// decode it.
  ///
  /// [requestId] ties the request to [cancelWaveform], which stops the
  /// running decode when the listener skips to another track.
  Future<List<double>?> extractWaveform({
    required String filePath,
    required int sampleCount,
    required String requestId,
  });

  /// Stops the request [requestId] if its decode is still running.
  Future<void> cancelWaveform(String requestId);

  /// Decodes [inputData] (an encoded segment in [formatHint] form) into raw
  /// little-endian 16-bit PCM at [sampleRate] and [channels], without header.
  ///
  /// Returns null when the host cannot decode the segment.
  Future<Uint8List?> decodePcm({
    required Uint8List inputData,
    required String formatHint,
    required int sampleRate,
    required int channels,
  });

  /// Encodes raw little-endian 16-bit PCM at [sampleRate] and [channels] into
  /// an AAC file in an MP4 container (M4A) at [bitrate].
  ///
  /// Returns null when the host cannot encode it. Android ships no MP3
  /// encoder, so AAC in M4A is the portable container for audio segments that
  /// must be re-encoded instead of copied.
  Future<Uint8List?> encodeM4a({
    required Uint8List pcm,
    required int sampleRate,
    required int channels,
    required int bitrate,
  });
}

/// [NativeAudioChannel] that always answers "not available".
final class UnsupportedNativeAudioChannel implements NativeAudioChannel {
  /// Creates the unsupported channel.
  const new();

  @override
  Future<List<double>?> extractWaveform({
    required String filePath,
    required int sampleCount,
    required String requestId,
  }) async => null;

  @override
  Future<void> cancelWaveform(String requestId) async {}

  @override
  Future<Uint8List?> decodePcm({
    required Uint8List inputData,
    required String formatHint,
    required int sampleRate,
    required int channels,
  }) async => null;

  @override
  Future<Uint8List?> encodeM4a({
    required Uint8List pcm,
    required int sampleRate,
    required int channels,
    required int bitrate,
  }) async => null;
}

/// [NativeAudioChannel] backed by the `com.dynamjobs.alloy/waveform` channel.
///
/// The Android side runs the decode on a worker thread and polls the cancel
/// set between codec buffers, so skipping tracks never queues a second decode
/// behind a stale one for long.
final class MethodChannelNativeAudioChannel implements NativeAudioChannel {
  /// Creates the channel-backed decoder.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/waveform');

  @override
  Future<List<double>?> extractWaveform({
    required String filePath,
    required int sampleCount,
    required String requestId,
  }) async {
    try {
      final peaks = await _channel.invokeMethod<List<dynamic>>(
        'extractWaveform',
        {
          'filePath': filePath,
          'sampleCount': sampleCount,
          'requestId': requestId,
        },
      );
      return peaks?.cast<double>();
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> cancelWaveform(String requestId) async {
    try {
      await _channel.invokeMethod<void>('cancelWaveform', {
        'requestId': requestId,
      });
    } on PlatformException {
      // The request already finished; there is nothing to stop.
    } on MissingPluginException {
      // The host has no waveform channel.
    }
  }

  @override
  Future<Uint8List?> decodePcm({
    required Uint8List inputData,
    required String formatHint,
    required int sampleRate,
    required int channels,
  }) async {
    try {
      return await _channel.invokeMethod<Uint8List>('decodePcm', {
        'inputData': inputData,
        'formatHint': formatHint,
        'sampleRate': sampleRate,
        'channels': channels,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<Uint8List?> encodeM4a({
    required Uint8List pcm,
    required int sampleRate,
    required int channels,
    required int bitrate,
  }) async {
    try {
      return await _channel.invokeMethod<Uint8List>('encodeM4a', {
        'pcm': pcm,
        'sampleRate': sampleRate,
        'channels': channels,
        'bitrate': bitrate,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

/// [NativeAudioChannel] for Linux, backed by the system `ffmpeg`.
///
/// Desktop distributions ship FFmpeg widely, but not always: a missing binary
/// only costs the waveform, never the playback. The CLI decodes to 8 kHz mono,
/// which is all the envelope needs, and the peaks are reduced off-thread.
final class FfmpegCliNativeAudioChannel implements NativeAudioChannel {
  /// Creates the CLI-backed decoder.
  const new();

  /// Rate of the envelope; only the shape matters, so keep it cheap.
  static const _peakSampleRate = 8000;

  @override
  Future<List<double>?> extractWaveform({
    required String filePath,
    required int sampleCount,
    required String requestId,
  }) async {
    try {
      final result = await Process.run('ffmpeg', [
        '-v',
        'error',
        '-i',
        filePath,
        '-ac',
        '1',
        '-ar',
        '$_peakSampleRate',
        '-f',
        's16le',
        'pipe:1',
      ]);
      if (result.exitCode != 0) return null;
      final bytes = result.stdout as Uint8List;
      if (bytes.isEmpty) return null;
      final peaks = await Isolate.run(
        () => _peaksFromPcm16(bytes, sampleCount),
      );
      return peaks.isEmpty ? null : peaks;
    } on ProcessException {
      // ffmpeg is not installed; the seek bar keeps the plain line.
      return null;
    }
  }

  @override
  Future<void> cancelWaveform(String requestId) async {
    // The CLI decode of one track is short and the result is dropped by the
    // caller when the token is already cancelled; nothing to stop here.
  }

  @override
  Future<Uint8List?> decodePcm({
    required Uint8List inputData,
    required String formatHint,
    required int sampleRate,
    required int channels,
  }) async {
    if (inputData.isEmpty) return null;
    final hint = formatHint.replaceAll(RegExp('[^a-zA-Z0-9]'), '');
    try {
      final temp = await Directory.systemTemp.createTemp('alloy_decode_');
      try {
        final input = File('${temp.path}/input.$hint');
        final output = File('${temp.path}/output.pcm');
        await input.writeAsBytes(inputData, flush: true);
        final ok = await _runFfmpeg([
          '-v',
          'error',
          '-y',
          '-i',
          input.path,
          '-ar',
          '$sampleRate',
          '-ac',
          '$channels',
          '-f',
          's16le',
          '-acodec',
          'pcm_s16le',
          output.path,
        ]);
        if (!ok) return null;
        final bytes = await output.readAsBytes();
        return bytes.isEmpty ? null : bytes;
      } finally {
        await temp.delete(recursive: true);
      }
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<Uint8List?> encodeM4a({
    required Uint8List pcm,
    required int sampleRate,
    required int channels,
    required int bitrate,
  }) async {
    if (pcm.isEmpty) return null;
    try {
      final temp = await Directory.systemTemp.createTemp('alloy_encode_');
      try {
        final input = File('${temp.path}/input.pcm');
        final output = File('${temp.path}/output.m4a');
        await input.writeAsBytes(pcm, flush: true);
        final ok = await _runFfmpeg([
          '-v',
          'error',
          '-y',
          '-f',
          's16le',
          '-ar',
          '$sampleRate',
          '-ac',
          '$channels',
          '-i',
          input.path,
          '-codec:a',
          'aac',
          '-b:a',
          '$bitrate',
          '-f',
          'ipod',
          output.path,
        ]);
        if (!ok) return null;
        final bytes = await output.readAsBytes();
        return bytes.isEmpty ? null : bytes;
      } finally {
        await temp.delete(recursive: true);
      }
    } on FileSystemException {
      return null;
    }
  }

  /// Runs `ffmpeg` with [args]; false when it fails or is not installed.
  Future<bool> _runFfmpeg(List<String> args) async {
    try {
      final result = await Process.run('ffmpeg', args);
      return result.exitCode == 0;
    } on ProcessException {
      // ffmpeg is not installed; the caller falls back to no audio.
      return false;
    }
  }
}

/// Normalized RMS peaks of 16-bit little-endian PCM; runs off-thread.
List<double> _peaksFromPcm16(Uint8List bytes, int sampleCount) {
  final samples = ByteData.sublistView(bytes);
  final total = samples.lengthInBytes ~/ 2;
  if (total == 0) return const [];

  final peaks = List<double>.filled(sampleCount, 0);
  var maxRms = 0.0;
  for (var i = 0; i < sampleCount; i++) {
    final start = i * total ~/ sampleCount;
    final end = math.min((i + 1) * total ~/ sampleCount, total);
    if (end <= start) continue;
    var sumSquares = 0.0;
    for (var j = start; j < end; j++) {
      final sample = samples.getInt16(j * 2, Endian.little).toDouble();
      sumSquares += sample * sample;
    }
    final rms = math.sqrt(sumSquares / (end - start));
    peaks[i] = rms;
    if (rms > maxRms) maxRms = rms;
  }

  if (maxRms <= 0) return List<double>.filled(sampleCount, 0);
  return [for (final peak in peaks) peak / maxRms];
}
