import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the last resolved artwork on screen while the next one loads.
///
/// Every track change creates a new artwork provider instance, which starts in
/// loading even when the extraction is already cached. Painting that frame as
/// a no-cover tile makes the cover blink between tracks; holding the previous
/// visual until the new one resolves turns the blink into a clean swap.
mixin ArtworkVisualTransition<W extends ConsumerStatefulWidget>
    on ConsumerState<W> {
  ArtworkVisual? _lastVisual;

  /// Watches [request] and returns its visual, keeping the previous one
  /// visible while the new request is loading.
  ArtworkVisual? watchArtworkVisual(ArtworkRequest request) {
    final state = ref.watch(artworkVisualProvider(request));
    final visual = state.value;
    if (visual != null) _lastVisual = visual;
    return visual ?? (state.isLoading ? _lastVisual : null);
  }
}
