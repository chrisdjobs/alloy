import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/library/presentation/library_detail_page.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Rectangular cover collage for playlists and favorites.
///
/// Fills the same block as [LibraryDetailCover] with a 3×2 mosaic, so every
/// cell stays close to square whatever the cover count. When there are fewer
/// than six covers they repeat in order, which also keeps equal covers apart.
/// The caller shows a single image when there is only one cover, so this
/// widget always draws a mosaic.
class PlaylistCoverCollage extends ConsumerWidget {
  /// Creates a collage from [artworks].
  const new({required this.artworks, super.key});

  /// Distinct covers to arrange, in order; at most six are used.
  final List<ArtworkRef> artworks;

  /// Cells per row and per column.
  static const _columns = 3;
  static const _rows = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final covers = artworks.take(6).toList(growable: false);
    if (covers.isEmpty) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: AppRadii.artwork,
      child: AspectRatio(
        aspectRatio: LibraryDetailCover.aspectRatio,
        child: Column(
          children: [
            for (var row = 0; row < _rows; row++) ...[
              if (row > 0) const SizedBox(height: AppSizing.collageGap),
              Expanded(
                child: Row(
                  children: [
                    for (var column = 0; column < _columns; column++) ...[
                      if (column > 0)
                        const SizedBox(width: AppSizing.collageGap),
                      Expanded(
                        child: _CollageTile(
                          artworkRef:
                              covers[(row * _columns + column) % covers.length],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One cell of the collage, cropped to fill its rectangle.
class _CollageTile extends ConsumerWidget {
  const new({required this.artworkRef});

  final ArtworkRef artworkRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visual = ref
        .watch(
          artworkVisualProvider((
            artworkRef: artworkRef,
            size: ArtworkSize.large,
          )),
        )
        .value;

    return ColoredBox(
      color: AppColors.surface,
      child: visual == null
          ? const SizedBox.expand()
          : Image.memory(
              visual.cover,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
    );
  }
}
