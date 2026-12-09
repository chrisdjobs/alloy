import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:material_ui/material_ui.dart';

/// Cover-derived accent shared by the player surfaces.
abstract final class CoverAccent {
  /// Accent for buttons and progress bars on the player.
  ///
  /// Uses the cover's accent, already lifted to a readable tone by the artwork
  /// pipeline, and falls back to the theme accent while there is no cover
  /// visual. Both the mini-player and the now-playing screen call this, so a
  /// track always paints the same color in both places.
  static Color of(BuildContext context, ArtworkVisual? visual) {
    return visual == null
        ? Theme.of(context).colorScheme.primary
        : Color(visual.accentColorArgb);
  }
}
