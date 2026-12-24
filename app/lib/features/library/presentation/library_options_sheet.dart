import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the options of [tab]: its sort order and, on Tracks, the row details.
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
            Text(_tabTitle(l10n, tab), style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.sortBy,
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: _sortChips(context, l10n, tab, options, notifier),
            ),
            if (tab == LibraryTab.tracks) ...[
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.showDuration,
                      style: AppTextStyles.trackTitle,
                    ),
                  ),
                  Switch(
                    value: options.showDuration,
                    onChanged: notifier.setShowDuration,
                    activeThumbColor: AppColors.onAccent,
                    activeTrackColor: Theme.of(context).colorScheme.primary,
                    inactiveThumbColor: AppColors.textMuted,
                    inactiveTrackColor: AppColors.outline,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

typedef _SortChoice<T> = ({T value, String label, IconData icon});

List<Widget> _sortChips(
  BuildContext context,
  AppLocalizations l10n,
  LibraryTab tab,
  LibraryViewOptions options,
  LibraryViewOptionsNotifier notifier,
) {
  final icons = context.icons;
  return switch (tab) {
    LibraryTab.tracks => _chips(
      selected: options.tracksSort,
      onSelected: notifier.setTracksSort,
      options: [
        (
          value: TrackSort.titleAscending,
          label: l10n.sortTitleAscending,
          icon: icons.sort,
        ),
        (
          value: TrackSort.titleDescending,
          label: l10n.sortTitleDescending,
          icon: icons.sort,
        ),
        (
          value: TrackSort.recentlyAdded,
          label: l10n.recentlyAdded,
          icon: icons.calendar,
        ),
        (
          value: TrackSort.oldestAdded,
          label: l10n.sortOldestAdded,
          icon: icons.calendar,
        ),
        (value: TrackSort.album, label: l10n.sortAlbum, icon: icons.album),
        (value: TrackSort.artist, label: l10n.sortArtist, icon: icons.artist),
        (
          value: TrackSort.yearNewest,
          label: l10n.sortYearNewest,
          icon: icons.calendar,
        ),
        (
          value: TrackSort.yearOldest,
          label: l10n.sortYearOldest,
          icon: icons.calendar,
        ),
        (
          value: TrackSort.duration,
          label: l10n.sortDuration,
          icon: icons.duration,
        ),
        (
          value: TrackSort.mostPlayed,
          label: l10n.mostPlayed,
          icon: icons.topPlayed,
        ),
      ],
    ),
    LibraryTab.playlists => _chips(
      selected: options.playlistsSort,
      onSelected: notifier.setPlaylistsSort,
      options: [
        (
          value: PlaylistSort.titleAscending,
          label: l10n.sortTitleAscending,
          icon: icons.sort,
        ),
        (
          value: PlaylistSort.titleDescending,
          label: l10n.sortTitleDescending,
          icon: icons.sort,
        ),
        (
          value: PlaylistSort.recentlyAdded,
          label: l10n.recentlyAdded,
          icon: icons.calendar,
        ),
      ],
    ),
    LibraryTab.artists => _chips(
      selected: options.artistsSort,
      onSelected: notifier.setArtistsSort,
      options: [
        (
          value: ArtistSort.titleAscending,
          label: l10n.sortTitleAscending,
          icon: icons.sort,
        ),
        (
          value: ArtistSort.titleDescending,
          label: l10n.sortTitleDescending,
          icon: icons.sort,
        ),
        (
          value: ArtistSort.mostTracks,
          label: l10n.mostTracks,
          icon: icons.track,
        ),
        (
          value: ArtistSort.mostAlbums,
          label: l10n.mostAlbums,
          icon: icons.album,
        ),
        (
          value: ArtistSort.mostPlayed,
          label: l10n.mostPlayed,
          icon: icons.topPlayed,
        ),
      ],
    ),
    LibraryTab.albums => _chips(
      selected: options.albumsSort,
      onSelected: notifier.setAlbumsSort,
      options: [
        (
          value: AlbumSort.titleAscending,
          label: l10n.sortTitleAscending,
          icon: icons.sort,
        ),
        (
          value: AlbumSort.titleDescending,
          label: l10n.sortTitleDescending,
          icon: icons.sort,
        ),
        (
          value: AlbumSort.yearNewest,
          label: l10n.sortYearNewest,
          icon: icons.calendar,
        ),
        (
          value: AlbumSort.yearOldest,
          label: l10n.sortYearOldest,
          icon: icons.calendar,
        ),
        (
          value: AlbumSort.recentlyAdded,
          label: l10n.recentlyAdded,
          icon: icons.calendar,
        ),
        (value: AlbumSort.artist, label: l10n.sortArtist, icon: icons.artist),
        (
          value: AlbumSort.mostTracks,
          label: l10n.mostTracks,
          icon: icons.track,
        ),
        (
          value: AlbumSort.mostPlayed,
          label: l10n.mostPlayed,
          icon: icons.topPlayed,
        ),
      ],
    ),
  };
}

List<Widget> _chips<T>({
  required List<_SortChoice<T>> options,
  required T selected,
  required ValueChanged<T> onSelected,
}) {
  return [
    for (final option in options)
      AppChoiceChip(
        label: option.label,
        icon: option.icon,
        selected: selected == option.value,
        onTap: () => onSelected(option.value),
      ),
  ];
}

String _tabTitle(AppLocalizations l10n, LibraryTab tab) {
  return switch (tab) {
    LibraryTab.tracks => l10n.libraryTracks,
    LibraryTab.playlists => l10n.libraryPlaylists,
    LibraryTab.artists => l10n.libraryArtists,
    LibraryTab.albums => l10n.libraryAlbums,
  };
}
