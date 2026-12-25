import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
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

/// Columns of the artist card and circle grids.
const int _artistColumns = 3;

/// Grid, circles or list of the artists in the library.
///
/// Rows and cards carry no options menu: a tap opens the artist, a long press
/// marks it and the selection header offers its actions.
class ArtistList extends StatelessWidget {
  /// Creates the artists view.
  const new({
    required this.artists,
    required this.onOpen,
    required this.controller,
    this.view = ArtistView.grid,
    this.currentArtistId,
    super.key,
  });

  /// Artists to draw, already ordered.
  final List<Artist> artists;

  /// Scroll controller wired by the caller's scrollbar.
  final ScrollController controller;

  /// Opens the detail of an artist.
  final ValueChanged<Artist> onOpen;

  /// Layout of the artists section.
  final ArtistView view;

  /// Id of the artist of the loaded track, when known.
  final String? currentArtistId;

  @override
  Widget build(BuildContext context) {
    if (view == ArtistView.list) {
      return ListView.builder(
        controller: controller,
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        itemCount: artists.length,
        itemBuilder: (context, index) {
          final artist = artists[index];
          return _ArtistRow(
            artist: artist,
            current: artist.id == currentArtistId,
            onTap: () => onOpen(artist),
          );
        },
      );
    }

    final cards = view == ArtistView.grid;
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.md;
        final available =
            constraints.maxWidth -
            AppSpacing.page * 2 -
            spacing * (_artistColumns - 1);
        final cellWidth = available / _artistColumns;
        final cardPadding = cards ? AppSizing.artistCardPadding : 0.0;
        final coverSize = cellWidth - cardPadding * 2;
        return GridView.builder(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _artistColumns,
            mainAxisExtent:
                cellWidth +
                (cards ? AppSizing.artistCardText : AppSizing.libraryTileText),
            crossAxisSpacing: spacing,
            mainAxisSpacing: cards ? spacing : AppSpacing.lg,
          ),
          itemCount: artists.length,
          itemBuilder: (context, index) {
            final artist = artists[index];
            return _ArtistCell(
              artist: artist,
              coverSize: coverSize,
              card: cards,
              cardPadding: cardPadding,
              current: artist.id == currentArtistId,
              onTap: () => onOpen(artist),
            );
          },
        );
      },
    );
  }
}

class _ArtistCell extends ConsumerWidget {
  const new({
    required this.artist,
    required this.coverSize,
    required this.card,
    required this.cardPadding,
    required this.current,
    required this.onTap,
  });

  final Artist artist;
  final double coverSize;
  final bool card;
  final double cardPadding;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final selected = ref.watch(
      librarySelectionProvider.select(
        (sections) =>
            sections[LibraryTab.artists]?.selected.contains(artist.id) ?? false,
      ),
    );
    final selecting = ref.watch(
      librarySelectionProvider.select(
        (sections) =>
            sections[LibraryTab.artists]?.selected.isNotEmpty ?? false,
      ),
    );
    final notifier = ref.read(librarySelectionProvider.notifier);
    void toggle() => notifier.toggleSelection(LibraryTab.artists, artist.id);
    final stats = l10n.libraryStats(
      l10n.trackCount(artist.trackCount),
      l10n.albumCount(artist.albumCount),
    );

    final cover = Stack(
      children: [
        ArtworkImage(
          artworkRef: artist.artworkRef,
          size: coverSize,
          borderRadius: card ? AppRadii.artwork : AppRadii.pill,
        ),
        if (selecting)
          Positioned(
            top: AppSpacing.xs,
            right: AppSpacing.xs,
            child: _SelectionBadge(selected: selected),
          ),
      ],
    );

    final lines = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          artist.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.trackTitle.copyWith(
            color: current ? accent : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          stats,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.trackArtist.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? accent.withValues(alpha: AppColors.selectionTint)
            : card
            ? AppColors.surface
            : Colors.transparent,
        borderRadius: AppRadii.artwork,
      ),
      child: InkWell(
        onTap: selecting ? toggle : onTap,
        onLongPress: toggle,
        enableFeedback: false,
        borderRadius: AppRadii.artwork,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: EdgeInsets.all(cardPadding),
          child: card
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cover,
                    const SizedBox(height: AppSpacing.sm),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        0,
                        AppSpacing.sm,
                        AppSpacing.md,
                      ),
                      child: lines,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cover,
                    const SizedBox(height: AppSpacing.md),
                    lines,
                  ],
                ),
        ),
      ),
    );
  }
}

class _ArtistRow extends ConsumerWidget {
  const new({required this.artist, required this.current, required this.onTap});

  final Artist artist;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final selected = ref.watch(
      librarySelectionProvider.select(
        (sections) =>
            sections[LibraryTab.artists]?.selected.contains(artist.id) ?? false,
      ),
    );
    final selecting = ref.watch(
      librarySelectionProvider.select(
        (sections) =>
            sections[LibraryTab.artists]?.selected.isNotEmpty ?? false,
      ),
    );
    final notifier = ref.read(librarySelectionProvider.notifier);
    void toggle() => notifier.toggleSelection(LibraryTab.artists, artist.id);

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
                ArtworkImage(artworkRef: artist.artworkRef),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        artist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackTitle.copyWith(
                          color: current ? accent : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.trackCount(artist.trackCount),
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

class _SelectionBadge extends StatelessWidget {
  const new({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // The scrim keeps the empty ring visible on any cover.
      decoration: const BoxDecoration(
        color: AppColors.backdropScrim,
        shape: BoxShape.circle,
      ),
      child: SelectionCircle(selected: selected),
    );
  }
}
