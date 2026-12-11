import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_selection_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:alloy/shared/widgets/selection_circle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Grid of the albums in the library.
///
/// Covers carry no options menu: a tap opens the album, a long press marks it
/// and the selection header offers its actions.
class AlbumGrid extends StatelessWidget {
  /// Creates the grid.
  const new({
    required this.albums,
    required this.onOpen,
    required this.controller,
    this.currentAlbumId,
    super.key,
  });

  /// Albums to draw, already ordered.
  final List<Album> albums;

  /// Scroll controller wired by the caller's scrollbar.
  final ScrollController controller;

  /// Opens the detail of an album.
  final ValueChanged<Album> onOpen;

  /// Id of the album of the loaded track, when known.
  final String? currentAlbumId;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 180,
        mainAxisExtent: 232,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.lg,
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final album = albums[index];
        return LayoutBuilder(
          builder: (context, constraints) => _AlbumTile(
            album: album,
            coverSize: constraints.maxWidth,
            current: album.id == currentAlbumId,
            onTap: () => onOpen(album),
          ),
        );
      },
    );
  }
}

class _AlbumTile extends ConsumerWidget {
  const new({
    required this.album,
    required this.coverSize,
    required this.current,
    required this.onTap,
  });

  final Album album;
  final double coverSize;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final selected = ref.watch(
      librarySelectionProvider.select(
        (sections) =>
            sections[LibraryTab.albums]?.selected.contains(album.id) ?? false,
      ),
    );
    final selecting = ref.watch(
      librarySelectionProvider.select(
        (sections) => sections[LibraryTab.albums]?.selected.isNotEmpty ?? false,
      ),
    );
    final notifier = ref.read(librarySelectionProvider.notifier);
    void toggle() => notifier.toggleSelection(LibraryTab.albums, album.id);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? accent.withValues(alpha: AppColors.selectionTint)
            : Colors.transparent,
        borderRadius: AppRadii.card,
      ),
      child: InkWell(
        onTap: selecting ? toggle : onTap,
        onLongPress: toggle,
        enableFeedback: false,
        borderRadius: AppRadii.card,
        splashFactory: NoSplash.splashFactory,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ArtworkImage(artworkRef: album.artworkRef, size: coverSize),
                if (selecting)
                  Positioned(
                    top: AppSpacing.sm,
                    right: AppSpacing.sm,
                    child: DecoratedBox(
                      // The scrim keeps the empty ring visible on any cover.
                      decoration: const BoxDecoration(
                        color: AppColors.backdropScrim,
                        shape: BoxShape.circle,
                      ),
                      child: SelectionCircle(selected: selected),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              album.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackTitle.copyWith(
                color: current ? accent : AppColors.textPrimary,
              ),
            ),
            if (album.artist != null)
              Text(
                album.artist!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            Text(
              l10n.trackCount(album.trackCount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackArtist.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
