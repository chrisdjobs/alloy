import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/album_view.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_options_sections.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the options of [tab]: its layout, sort order, row details and the
/// shared tab controls.
Future<void> showLibraryOptionsSheet(BuildContext context, LibraryTab tab) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => LibraryOptionsSheet(tab: tab),
  );
}

/// Bottom sheet with the customization of one library tab.
class LibraryOptionsSheet extends ConsumerWidget {
  /// Creates the sheet of [tab].
  const new({required this.tab, super.key});

  /// Tab whose options are edited.
  final LibraryTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final options = ref.watch(libraryViewOptionsProvider);
    final notifier = ref.read(libraryViewOptionsProvider.notifier);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: AppSizing.sheetHandleWidth,
                height: AppSizing.sheetHandleHeight,
                decoration: const BoxDecoration(
                  color: AppColors.outline,
                  borderRadius: AppRadii.pill,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(libraryTabLabel(l10n, tab), style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.xl),
            ..._spaced(_tabSections(context, l10n, tab, options, notifier)),
            const SizedBox(height: AppSpacing.xl),
            const LibraryTabsSection(),
            const SizedBox(height: AppSpacing.xl),
            const LibraryTabSizeSection(),
          ],
        ),
      ),
    );
  }
}

/// Puts the shared section gap between consecutive [children].
List<Widget> _spaced(List<Widget> children) {
  return [
    for (var index = 0; index < children.length; index++) ...[
      if (index > 0) const SizedBox(height: AppSpacing.xl),
      children[index],
    ],
  ];
}

List<Widget> _tabSections(
  BuildContext context,
  AppLocalizations l10n,
  LibraryTab tab,
  LibraryViewOptions options,
  LibraryViewOptionsNotifier notifier,
) {
  final icons = context.icons;
  return switch (tab) {
    LibraryTab.tracks => [
      _sortTracksSection(context, l10n, options, notifier),
      LibraryOptionsSwitchRow(
        label: l10n.showDuration,
        value: options.showDuration,
        onChanged: notifier.setShowDuration,
      ),
    ],
    LibraryTab.playlists => [
      LibraryChipSection<PlaylistSort>(
        title: l10n.sortBy,
        choices: [
          LibraryOptionChoice(
            value: PlaylistSort.titleAscending,
            label: l10n.sortTitleAscending,
            icon: icons.sortAscending,
          ),
          LibraryOptionChoice(
            value: PlaylistSort.titleDescending,
            label: l10n.sortTitleDescending,
            icon: icons.sortDescending,
          ),
          LibraryOptionChoice(
            value: PlaylistSort.recentlyAdded,
            label: l10n.recentlyAdded,
            icon: icons.sortRecentlyAdded,
          ),
        ],
        selected: options.playlistsSort,
        onSelected: notifier.setPlaylistsSort,
      ),
    ],
    LibraryTab.artists => [
      LibraryChipSection<ArtistView>(
        title: l10n.libraryView,
        choices: [
          LibraryOptionChoice(
            value: ArtistView.grid,
            label: l10n.viewGrid,
            icon: icons.viewGrid,
          ),
          LibraryOptionChoice(
            value: ArtistView.circles,
            label: l10n.viewCircles,
            icon: icons.viewCircles,
          ),
          LibraryOptionChoice(
            value: ArtistView.list,
            label: l10n.viewList,
            icon: icons.viewList,
          ),
        ],
        selected: options.artistsView,
        onSelected: notifier.setArtistsView,
      ),
      _sortArtistsSection(context, l10n, options, notifier),
      LibraryChipSection<ArtistGroupBy>(
        title: l10n.libraryGroupBy,
        choices: [
          LibraryOptionChoice(
            value: ArtistGroupBy.songArtist,
            label: l10n.songArtist,
            icon: icons.songArtist,
          ),
          LibraryOptionChoice(
            value: ArtistGroupBy.albumArtist,
            label: l10n.trackAlbumArtist,
            icon: icons.albumArtist,
          ),
        ],
        selected: options.artistsGroupBy,
        onSelected: notifier.setArtistsGroupBy,
      ),
      LibraryOptionsSwitchRow(
        label: l10n.hideUnknown,
        value: options.hideUnknownArtists,
        onChanged: notifier.setHideUnknownArtists,
      ),
      LibraryOptionsSwitchRow(
        label: l10n.splitCollaborations,
        value: options.splitCollaborations,
        onChanged: notifier.setSplitCollaborations,
      ),
    ],
    LibraryTab.albums => [
      LibraryChipSection<AlbumView>(
        title: l10n.libraryView,
        choices: [
          LibraryOptionChoice(
            value: AlbumView.circles,
            label: l10n.viewCircles,
            icon: icons.viewCircles,
          ),
          LibraryOptionChoice(
            value: AlbumView.rounded,
            label: l10n.viewRounded,
            icon: icons.viewGrid,
          ),
          LibraryOptionChoice(
            value: AlbumView.list,
            label: l10n.viewList,
            icon: icons.viewList,
          ),
        ],
        selected: options.albumsView,
        onSelected: notifier.setAlbumsView,
      ),
      LibraryChipSection<AlbumColumns>(
        title: l10n.libraryColumns,
        choices: [
          for (final columns in AlbumColumns.values)
            LibraryOptionChoice(
              value: columns,
              label: '${columns.count}',
              icon: icons.columns,
            ),
        ],
        selected: options.albumsColumns,
        onSelected: notifier.setAlbumsColumns,
      ),
      _sortAlbumsSection(context, l10n, options, notifier),
    ],
  };
}

LibraryChipSection<TrackSort> _sortTracksSection(
  BuildContext context,
  AppLocalizations l10n,
  LibraryViewOptions options,
  LibraryViewOptionsNotifier notifier,
) {
  final icons = context.icons;
  return LibraryChipSection<TrackSort>(
    title: l10n.sortBy,
    choices: [
      LibraryOptionChoice(
        value: TrackSort.titleAscending,
        label: l10n.sortTitleAscending,
        icon: icons.sortAscending,
      ),
      LibraryOptionChoice(
        value: TrackSort.titleDescending,
        label: l10n.sortTitleDescending,
        icon: icons.sortDescending,
      ),
      LibraryOptionChoice(
        value: TrackSort.recentlyAdded,
        label: l10n.recentlyAdded,
        icon: icons.sortRecentlyAdded,
      ),
      LibraryOptionChoice(
        value: TrackSort.oldestAdded,
        label: l10n.sortOldestAdded,
        icon: icons.sortOldestAdded,
      ),
      LibraryOptionChoice(
        value: TrackSort.album,
        label: l10n.sortAlbum,
        icon: icons.sortAscending,
      ),
      LibraryOptionChoice(
        value: TrackSort.artist,
        label: l10n.sortArtist,
        icon: icons.sortAscending,
      ),
      LibraryOptionChoice(
        value: TrackSort.yearNewest,
        label: l10n.sortYearNewest,
        icon: icons.sortYearNewest,
      ),
      LibraryOptionChoice(
        value: TrackSort.yearOldest,
        label: l10n.sortYearOldest,
        icon: icons.sortYearOldest,
      ),
      LibraryOptionChoice(
        value: TrackSort.duration,
        label: l10n.sortDuration,
        icon: icons.duration,
      ),
      LibraryOptionChoice(
        value: TrackSort.mostPlayed,
        label: l10n.mostPlayed,
        icon: icons.mostPlayed,
      ),
    ],
    selected: options.tracksSort,
    onSelected: notifier.setTracksSort,
  );
}

LibraryChipSection<ArtistSort> _sortArtistsSection(
  BuildContext context,
  AppLocalizations l10n,
  LibraryViewOptions options,
  LibraryViewOptionsNotifier notifier,
) {
  final icons = context.icons;
  return LibraryChipSection<ArtistSort>(
    title: l10n.sortBy,
    choices: [
      LibraryOptionChoice(
        value: ArtistSort.titleAscending,
        label: l10n.sortTitleAscending,
        icon: icons.sortAscending,
      ),
      LibraryOptionChoice(
        value: ArtistSort.titleDescending,
        label: l10n.sortTitleDescending,
        icon: icons.sortDescending,
      ),
      LibraryOptionChoice(
        value: ArtistSort.mostTracks,
        label: l10n.mostTracks,
        icon: icons.sort,
      ),
      LibraryOptionChoice(
        value: ArtistSort.mostAlbums,
        label: l10n.mostAlbums,
        icon: icons.sort,
      ),
      LibraryOptionChoice(
        value: ArtistSort.mostPlayed,
        label: l10n.mostPlayed,
        icon: icons.mostPlayed,
      ),
    ],
    selected: options.artistsSort,
    onSelected: notifier.setArtistsSort,
  );
}

LibraryChipSection<AlbumSort> _sortAlbumsSection(
  BuildContext context,
  AppLocalizations l10n,
  LibraryViewOptions options,
  LibraryViewOptionsNotifier notifier,
) {
  final icons = context.icons;
  return LibraryChipSection<AlbumSort>(
    title: l10n.sortBy,
    choices: [
      LibraryOptionChoice(
        value: AlbumSort.titleAscending,
        label: l10n.sortTitleAscending,
        icon: icons.sortAscending,
      ),
      LibraryOptionChoice(
        value: AlbumSort.titleDescending,
        label: l10n.sortTitleDescending,
        icon: icons.sortDescending,
      ),
      LibraryOptionChoice(
        value: AlbumSort.yearNewest,
        label: l10n.sortYearNewest,
        icon: icons.sortYearNewest,
      ),
      LibraryOptionChoice(
        value: AlbumSort.yearOldest,
        label: l10n.sortYearOldest,
        icon: icons.sortYearOldest,
      ),
      LibraryOptionChoice(
        value: AlbumSort.recentlyAdded,
        label: l10n.recentlyAdded,
        icon: icons.sortRecentlyAdded,
      ),
      LibraryOptionChoice(
        value: AlbumSort.artist,
        label: l10n.sortArtist,
        icon: icons.sortAscending,
      ),
      LibraryOptionChoice(
        value: AlbumSort.mostTracks,
        label: l10n.mostTracks,
        icon: icons.sort,
      ),
      LibraryOptionChoice(
        value: AlbumSort.mostPlayed,
        label: l10n.mostPlayed,
        icon: icons.mostPlayed,
      ),
    ],
    selected: options.albumsSort,
    onSelected: notifier.setAlbumsSort,
  );
}
