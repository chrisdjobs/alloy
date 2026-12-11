import 'dart:async';

import 'package:alloy/core/platform/audio_waveform_extractor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'track_waveform_provider.g.dart';

/// Extracts waveforms for local files; tests override it with a fake.
final audioWaveformExtractorProvider = Provider<AudioWaveformExtractor>(
  (ref) => const CachedAudioWaveformExtractor(),
);

/// Waveform peaks for the audio file at [filePath], or null when unavailable.
///
/// Kept alive briefly so reopening the panel reuses the in-memory list; the
/// extractor's disk cache absorbs the rest.
@riverpod
Future<List<double>?> trackWaveform(Ref ref, String filePath) {
  final link = ref.keepAlive();
  final timer = Timer(const Duration(seconds: 30), link.close);
  ref.onDispose(timer.cancel);
  return ref.watch(audioWaveformExtractorProvider).peaks(filePath);
}
