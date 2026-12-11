import 'package:alloy/core/platform/audio_waveform_extractor.dart';
import 'package:alloy/core/platform/waveform_cancel_token.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'track_waveform_provider.g.dart';

/// Extracts waveforms for local files; tests override it with a fake.
final audioWaveformExtractorProvider = Provider<AudioWaveformExtractor>(
  (ref) => const CachedAudioWaveformExtractor(),
);

/// Keeps only the waveform request of the track that is playing.
///
/// Skipping tracks fast cancels the previous request, so a stale file is
/// dropped instead of holding the decoder while the new track waits.
final class WaveformRequestTracker {
  WaveformCancelToken? _active;

  /// Cancels the previous request and opens a new one.
  WaveformCancelToken begin() {
    _active?.cancel();
    final token = WaveformCancelToken();
    _active = token;
    return token;
  }

  /// Ends [token]; only clears the active slot if a newer request owns it.
  void end(WaveformCancelToken token) {
    token.cancel();
    if (identical(_active, token)) _active = null;
  }
}

/// Single tracker shared by every waveform request.
final waveformRequestTrackerProvider = Provider<WaveformRequestTracker>(
  (ref) => WaveformRequestTracker(),
);

/// Waveform peaks for the audio file at [filePath], or null when unavailable.
///
/// Starting a new track cancels the pending request, and the extractor drops
/// the cancelled result without writing it to the disk cache. That cache still
/// makes reopening the panel cheap.
@riverpod
Future<List<double>?> trackWaveform(Ref ref, String filePath) {
  final tracker = ref.watch(waveformRequestTrackerProvider);
  final token = tracker.begin();
  ref.onDispose(() => tracker.end(token));
  return ref
      .watch(audioWaveformExtractorProvider)
      .peaks(filePath, cancelToken: token);
}
