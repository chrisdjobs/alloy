import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/native_audio_channel.dart';
import 'package:alloy/core/platform/waveform_cancel_token.dart';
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

/// [AudioWaveformExtractor] backed by the host decoder, with a disk cache.
///
/// The host streams the decode and accumulates the energy windows on the way
/// (MediaCodec on Android), so no temporary audio file is written and the
/// whole track never sits in memory. The cache keeps each waveform to a few
/// hundred bytes and is keyed by the file signature, so a re-encoded file
/// never serves a stale shape.
final class CachedAudioWaveformExtractor implements AudioWaveformExtractor {
  /// Creates the extractor.
  ///
  /// [channel] does the decoding; [sampleCount] is how many peaks each
  /// waveform carries.
  new({required this.channel, this.sampleCount = defaultSampleCount});

  /// Bars a waveform is sampled into; enough for the widest seek bar.
  static const defaultSampleCount = 240;

  /// Leading byte of every cache entry; bump it if the format changes.
  static const _cacheVersion = 2;

  /// Host decoder that produces the peaks.
  final NativeAudioChannel channel;

  /// Number of peaks [peaks] returns for a decodable file.
  final int sampleCount;

  /// Counter that keeps the request ids of one extractor unique.
  var _nextRequest = 0;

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

    final requestId =
        '${DateTime.now().microsecondsSinceEpoch}_${_nextRequest++}';
    cancelToken?.onCancel = () {
      unawaited(channel.cancelWaveform(requestId));
    };
    try {
      final peaks = await channel.extractWaveform(
        filePath: filePath,
        sampleCount: sampleCount,
        requestId: requestId,
      );
      if (peaks == null || peaks.isEmpty) return null;
      // The decode answers after a cancellation too; a stale result is
      // dropped instead of being returned and written to the cache.
      if (cancelToken?.isCancelled ?? false) return null;
      await _writeCache(key, peaks);
      return peaks;
    } on Exception catch (error) {
      // A damaged file or a host without a decoder keeps the plain bar.
      Logger.warning('Could not read the waveform of $filePath: $error');
      return null;
    } finally {
      cancelToken?.onCancel = null;
    }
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
