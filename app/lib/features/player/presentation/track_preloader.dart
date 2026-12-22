import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/presentation/track_waveform_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Preloader that warms the next or previous track before a skip.
final trackPreloaderProvider = Provider<TrackPreloader>(TrackPreloader.new);

/// Warms a neighbour track's cover and waveform ahead of a skip.
///
/// The pill, glow and now-playing panel read the cover's accent and the
/// waveform as soon as the track changes; preparing them first avoids a frame
/// with the default accent or a plain seek bar.
final class TrackPreloader {
  /// Creates a preloader that reads through the given ref.
  new(this._ref);

  final Ref _ref;

  /// Sequence of preloads; a newer skip drops the older preload.
  var _request = 0;

  /// Prepares [track]'s cover and waveform.
  ///
  /// A null [track] only drops the pending preload. Failures are ignored: the
  /// normal request still runs when the track becomes current.
  Future<void> preload(Track? track) async {
    final request = ++_request;
    if (track == null) return;
    try {
      final artwork = track.artworkRef;
      if (artwork != null) {
        // Small first: one extraction writes every cached size, so the large
        // request then reads what the small one produced.
        await _ref.read(
          artworkVisualProvider((artworkRef: artwork, size: ArtworkSize.small))
              .future,
        );
        if (request != _request) return;
        await _ref.read(
          artworkVisualProvider((artworkRef: artwork, size: ArtworkSize.large))
              .future,
        );
        if (request != _request) return;
      }
      await _preloadWaveform(track.sourceItemId);
    } on Object {
      // A neighbour that cannot be prepared resolves when it becomes current.
    }
  }

  /// Extracts the waveform of [filePath] into the cache.
  ///
  /// The waveform provider is auto-disposed, so a one-off read would drop it
  /// at the next frame and cancel the decode. Listening until it resolves
  /// keeps the request alive and shares it with the seek bar when it opens.
  Future<void> _preloadWaveform(String filePath) async {
    final provider = trackWaveformProvider(filePath);
    final subscription = _ref.listen(provider, (_, _) {});
    try {
      await _ref.read(provider.future);
    } finally {
      subscription.close();
    }
  }
}
