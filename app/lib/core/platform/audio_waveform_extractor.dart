import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/waveform_cancel_token.dart';
import 'package:audio_decoder/audio_decoder.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Reads the normalized amplitude envelope of a local audio file.
abstract interface class AudioWaveformExtractor {
  /// Peaks for the file at [filePath], normalized to 0.0–1.0, or null when
  /// the file is missing, cannot be decoded, or [cancelToken] was cancelled
  /// before the work finished.
  Future<List<double>?> peaks(
    String filePath, {
    WaveformCancelToken? cancelToken,
  });
}

/// [AudioWaveformExtractor] backed by the platform decoder, with a disk cache.
///
/// Peaks come from the decoder's `getWaveform`, which resolves the whole track
/// inside its own native thread (MediaCodec on Android, GStreamer on Linux):
/// the UI isolate only awaits the finished list and no temporary WAV is
/// written. The cache keeps each waveform to a few hundred bytes and is keyed
/// by the file signature, so a re-encoded file never serves a stale shape.
final class CachedAudioWaveformExtractor implements AudioWaveformExtractor {
  /// Creates the extractor.
  const new({this.sampleCount = defaultSampleCount});

  /// Bars a waveform is sampled into; enough for the widest seek bar.
  static const defaultSampleCount = 240;

  /// Leading byte of every cache entry; bump it if the format changes.
  static const _cacheVersion = 1;

  /// Number of peaks [peaks] returns for a decodable file.
  final int sampleCount;

  @override
  Future<List<double>?> peaks(
    String filePath, {
    WaveformCancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) return null;

    final key = _cacheKey(filePath);
    if (key == null) return null;

    final cached = await _readCache(key);
    if (cached != null) return cached;
    // A skip may have happened while the cache was read; do not start the
    // expensive decode for a track that is no longer playing.
    if (cancelToken?.isCancelled ?? false) return null;

    final List<double> peaks;
    try {
      peaks = await AudioDecoder.getWaveform(
        filePath,
        numberOfSamples: sampleCount,
      );
    } on Exception catch (error) {
      // A damaged file or a platform without a decoder keeps the plain bar.
      Logger.warning('Could not read the waveform of $filePath: $error');
      return null;
    }
    // The native decode cannot be interrupted, but a stale result is dropped
    // instead of being returned and written to the cache.
    if (cancelToken?.isCancelled ?? false) return null;
    await _writeCache(key, peaks);
    return peaks;
  }

  /// Cache identity of [filePath], or null when the file is not there.
  ///
  /// Size and modification time make the key change when the file does.
  String? _cacheKey(String filePath) {
    try {
      final file = File(filePath);
      if (!file.existsSync()) return null;
      final stat = file.statSync();
      final signature =
          '$filePath|${stat.size}|${stat.modified.microsecondsSinceEpoch}';
      return sha256.convert(utf8.encode(signature)).toString();
    } on FileSystemException {
      return null;
    }
  }

  Future<List<double>?> _readCache(String key) async {
    try {
      final file = File(p.join(await _cacheDirectory(), '$key.peaks'));
      if (!file.existsSync()) return null;
      final bytes = await file.readAsBytes();
      if (bytes.length < 2 || bytes.first != _cacheVersion) return null;
      return [for (final byte in bytes.skip(1)) byte / 255];
    } on Exception {
      return null;
    }
  }

  Future<void> _writeCache(String key, List<double> peaks) async {
    try {
      final directory = await _cacheDirectory();
      await Directory(directory).create(recursive: true);
      final bytes = BytesBuilder(copy: false)
        ..addByte(_cacheVersion)
        ..add([for (final peak in peaks) (peak.clamp(0.0, 1.0) * 255).round()]);
      final file = File(p.join(directory, '$key.peaks'));
      await file.writeAsBytes(bytes.takeBytes());
    } on Exception {
      // A cache miss only costs one extra decode; never fail the UI for it.
    }
  }

  Future<String> _cacheDirectory() async {
    final root = await getApplicationCacheDirectory();
    return p.join(root.path, 'waveforms');
  }
}
