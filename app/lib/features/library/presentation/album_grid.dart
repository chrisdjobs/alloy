import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/album_view.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_selection_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:alloy/shared/widgets/selection_circle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Grid or list of the albums in the library.
///
/// Covers carry no options menu: a tap opens the album, a long press marks it
/// and the selection header offers its actions.
class AlbumGrid extends StatelessWidget {
  /// Creates the albums view.
  const new({
    required this.albums,
    required this.onOpen,
    required this.controller,
    this.view = AlbumView.circles,
    this.columns = AlbumColumns.three,
    this.currentAlbumId,
    super.key,
  });

  /// Albums to draw, already ordered.
  final List<Album> albums;

  /// Scroll controller wired by the caller's scrollbar.
  final ScrollController controller;

  /// Opens the detail of an album.
  final ValueChanged<Album> onOpen;

  /// Layout of the albums section.
  final AlbumView view;

  /// Covers per row of the grid layouts.
  final AlbumColumns columns;

  /// Id of the album of the loaded track, when known.
  final String? currentAlbumId;

  @override
  Widget build(BuildContext context) {
    if (view == AlbumView.list) {
      return ListView.builder(
        controller: controller,
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        itemCount: albums.length,
        itemBuilder: (context, index) {
          final album = albums[index];
          return _AlbumRow(
            album: album,
            current: album.id == currentAlbumId,
            onTap: () => onOpen(album),
          );
        },
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.md;
        final available =
            constraints.maxWidth -
            AppSpacing.page * 2 -
            spacing * (columns.count - 1);
        final coverSize = available / columns.count;
        return GridView.builder(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns.count,
            mainAxisExtent: coverSize + AppSizing.libraryTileText,
            crossAxisSpacing: spacing,
            mainAxisSpacing: AppSpacing.lg,
          ),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
            return _AlbumTile(
              album: album,
              coverSize: coverSize,
              circular: view == AlbumView.circles,
              current: album.id == currentAlbumId,
              onTap: () => onOpen(album),
            );
          },
        );
      },
    );
  }
}

/// Artist line of [album], or the unknown placeholder when it has none.
String _albumArtistLabel(AppLocalizations l10n, Album album) {
  final artist = album.artist?.trim();
  return artist == null || artist.isEmpty ? l10n.unknownArtist : artist;
}

class _AlbumTile extends ConsumerWidget {
  const new({
    required this.album,
    required this.coverSize,
    required this.circular,
    required this.current,
    required this.onTap,
  });

  final Album album;
  final double coverSize;
  final bool circular;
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
                ArtworkImage(
                  artworkRef: album.artworkRef,
                  size: coverSize,
                  borderRadius: circular ? AppRadii.pill : AppRadii.artwork,
                ),
                if (selecting)
                  Positioned(
                    top: AppSpacing.xs,
                    right: AppSpacing.xs,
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
            const SizedBox(height: AppSpacing.md),
            Text(
              album.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackTitle.copyWith(
                color: current ? accent : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _albumArtistLabel(l10n, album),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackArtist.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlbumRow extends ConsumerWidget {
  const new({required this.album, required this.current, required this.onTap});

  final Album album;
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

    return ColoredBox(
      color: selected
          ? accent.withValues(alpha: AppColors.selectionTint)
          : Colors.transparent,
      child: InkWell(
        onTap: selecting ? toggle : onTap,
        onLongPress: toggle,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: SizedBox(
            height: AppSizing.trackRow,
            child: Row(
              children: [
                ArtworkImage(artworkRef: album.artworkRef),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        album.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackTitle.copyWith(
                          color: current ? accent : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        _albumArtistLabel(l10n, album),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackArtist.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: selecting
                      ? AppSizing.selectionDot
                      : AppSizing.trackMenuIcon,
                  child: Center(
                    child: selecting
                        ? SelectionCircle(selected: selected)
                        : Icon(
                            context.icons.forward,
                            color: AppColors.textMuted,
                            size: 18,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
