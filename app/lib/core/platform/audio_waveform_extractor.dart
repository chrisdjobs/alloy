import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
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
/// The decoder's own `getWaveform` keeps the whole track in memory and
/// overflows the heap on Android, so this converts the file to a small mono
/// WAV first (the platform encoder streams it to disk) and reduces that to
/// peaks in an isolate. The cache keeps each waveform to a few hundred bytes
/// and is keyed by the file signature, so a re-encoded file never serves a
/// stale shape.
final class CachedAudioWaveformExtractor implements AudioWaveformExtractor {
  /// Creates the extractor.
  const new({this.sampleCount = defaultSampleCount});

  /// Bars a waveform is sampled into; enough for the widest seek bar.
  static const defaultSampleCount = 240;

  /// Rate of the temporary WAV; only the envelope matters, so keep it cheap.
  static const _peakSampleRate = 8000;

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

    final peaks = await _decode(filePath, cancelToken: cancelToken);
    if (peaks == null) return null;
    // The decode cannot be interrupted, but a stale result is dropped instead
    // of being returned and written to the cache.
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

  Future<List<double>?> _decode(
    String filePath, {
    WaveformCancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) return null;
    File? wav;
    try {
      final directory = await _cacheDirectory();
      await Directory(directory).create(recursive: true);
      wav = File(
        p.join(
          directory,
          'decode_${DateTime.now().microsecondsSinceEpoch}.wav',
        ),
      );
      // The conversion is the expensive step; skip it for a stale request.
      if (cancelToken?.isCancelled ?? false) return null;
      await AudioDecoder.convertToWav(
        filePath,
        wav.path,
        sampleRate: _peakSampleRate,
        channels: 1,
        bitDepth: 16,
      );
      if (cancelToken?.isCancelled ?? false) return null;
      final bytes = await wav.readAsBytes();
      if (cancelToken?.isCancelled ?? false) return null;
      final peaks = await Isolate.run(() => _peaksFromWav(bytes, sampleCount));
      if (cancelToken?.isCancelled ?? false) return null;
      return peaks.isEmpty ? null : peaks;
    } on Exception catch (error) {
      // A damaged file or a platform without a decoder keeps the plain bar.
      Logger.warning('Could not read the waveform of $filePath: $error');
      return null;
    } finally {
      try {
        if (wav != null && wav.existsSync()) await wav.delete();
      } on FileSystemException {
        // A leftover temp file only costs disk until the OS clears the cache.
      }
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

/// Normalized RMS peaks of the 16-bit PCM inside a WAV file; runs off-thread.
List<double> _peaksFromWav(Uint8List bytes, int sampleCount) {
  final data = _wavDataRange(bytes);
  if (data == null) return const [];

  final samples = ByteData.sublistView(bytes, data.start, data.end);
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

/// Byte range of the `data` chunk in a RIFF/WAVE file, or null if malformed.
({int start, int end})? _wavDataRange(Uint8List bytes) {
  if (bytes.length < 12 ||
      String.fromCharCodes(bytes, 0, 4) != 'RIFF' ||
      String.fromCharCodes(bytes, 8, 12) != 'WAVE') {
    return null;
  }
  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes, offset, offset + 4);
    final size = ByteData.sublistView(
      bytes,
      offset + 4,
      offset + 8,
    ).getUint32(0, Endian.little);
    final chunkStart = offset + 8;
    if (id == 'data') {
      return (
        start: chunkStart,
        end: math.min(chunkStart + size, bytes.length),
      );
    }
    // Chunks are padded to an even size.
    offset = chunkStart + size + (size.isOdd ? 1 : 0);
  }
  return null;
}
