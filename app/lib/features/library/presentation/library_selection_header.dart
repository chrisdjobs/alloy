import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/grouped_options_menu.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:material_ui/material_ui.dart';

/// Actions the selection header offers for the marked items.
enum LibrarySelectionAction {
  /// Plays the marked tracks in list order.
  play,

  /// Inserts the marked tracks right after the current one.
  playNext,

  /// Appends the marked tracks to the end of the queue.
  addToQueue,

  /// Adds the marked tracks to a custom playlist.
  addToPlaylist,

  /// Flips the favorite flag of the marked tracks.
  toggleFavorite,

  /// Opens the artist of the single marked album or track.
  viewArtist,

  /// Opens the album of the single marked track.
  viewAlbum,

  /// Opens the editor of the single marked item.
  edit,

  /// Hides the marked tracks from the statistics.
  hideFromStatistics,

  /// Hides the marked tracks from the library browse.
  hideFromLibrary,

  /// Pins the marked items on top of their section.
  pinOnTop,

  /// Deletes the files of the marked items from the device.
  delete,
}

/// Page header shown while items of [tab] are marked.
///
/// The three dots hold the actions: the options of the marked item when only
/// one is marked, and the bulk actions when several are. Items never carry
/// their own three dots, so artists and albums keep their arrow and cover
/// clean.
class LibrarySelectionHeader extends StatelessWidget {
  /// Creates the header for the current selection of [tab].
  const new({
    required this.tab,
    required this.count,
    required this.allFavorite,
    required this.onAction,
    required this.onClose,
    required this.onSelectAll,
    this.track,
    this.artist,
    this.album,
    super.key,
  });

  /// Section whose items are marked.
  final LibraryTab tab;

  /// How many items are marked.
  final int count;

  /// Whether every marked track is already a favorite.
  final bool allFavorite;

  /// Called with the chosen action.
  final ValueChanged<LibrarySelectionAction> onAction;

  /// Leaves the selection mode.
  final VoidCallback onClose;

  /// Marks every item of the section.
  final VoidCallback onSelectAll;

  /// Marked track when [tab] is tracks and only one is marked.
  final Track? track;

  /// Marked artist when [tab] is artists and only one is marked.
  final Artist? artist;

  /// Marked album when [tab] is albums and only one is marked.
  final Album? album;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlloyPageHeader(
      title: l10n.selectedCount(count),
      leading: IconButton(
        onPressed: onClose,
        tooltip: l10n.cancel,
        icon: Icon(context.icons.close, color: AppColors.textPrimary),
      ),
      actions: [
        TextButton(
          onPressed: onSelectAll,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.primary,
          ),
          child: Text(l10n.all),
        ),
        GroupedOptionsMenuButton<LibrarySelectionAction>(
          groups: _groups(context, l10n),
          onSelected: onAction,
        ),
      ],
    );
  }

  /// Actions grouped by what they change.
  List<List<OptionsMenuEntry<LibrarySelectionAction>>> _groups(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final icons = context.icons;
    final accent = Theme.of(context).colorScheme.primary;
    final single = count == 1;
    final tracks = tab == LibraryTab.tracks;
    final favorite = tracks && allFavorite;

    return [
      [
        OptionsMenuEntry(
          action: LibrarySelectionAction.play,
          icon: icons.play,
          label: l10n.play,
          iconColor: accent,
        ),
        OptionsMenuEntry(
          action: LibrarySelectionAction.playNext,
          icon: icons.playNext,
          label: l10n.playNext,
        ),
        OptionsMenuEntry(
          action: LibrarySelectionAction.addToQueue,
          icon: icons.queue,
          label: l10n.addToQueue,
        ),
      ],
      [
        OptionsMenuEntry(
          action: LibrarySelectionAction.addToPlaylist,
          icon: icons.playlistAdd,
          label: l10n.addToPlaylist,
        ),
        if (tracks)
          OptionsMenuEntry(
            action: LibrarySelectionAction.toggleFavorite,
            icon: favorite ? icons.favoriteFilled : icons.favorite,
            label: favorite ? l10n.unfavorite : l10n.favorite,
            iconColor: favorite ? accent : null,
          ),
        if (single && track != null) ...[
          OptionsMenuEntry(
            action: LibrarySelectionAction.viewAlbum,
            icon: icons.album,
            label: l10n.viewAlbum,
            enabled: track!.album?.trim().isNotEmpty ?? false,
          ),
          OptionsMenuEntry(
            action: LibrarySelectionAction.viewArtist,
            icon: icons.artist,
            label: l10n.viewArtist,
            enabled: track!.artist?.trim().isNotEmpty ?? false,
          ),
        ],
        if (single && album != null)
          OptionsMenuEntry(
            action: LibrarySelectionAction.viewArtist,
            icon: icons.artist,
            label: l10n.viewArtist,
            enabled: album!.artist?.trim().isNotEmpty ?? false,
          ),
      ],
      if (single)
        [
          OptionsMenuEntry(
            action: LibrarySelectionAction.edit,
            icon: icons.edit,
            label: switch (tab) {
              LibraryTab.tracks => l10n.editTrack,
              LibraryTab.artists => l10n.editArtist,
              LibraryTab.albums => l10n.editAlbum,
              LibraryTab.playlists => l10n.editTrack,
            },
          ),
        ],
      [
        OptionsMenuEntry(
          action: LibrarySelectionAction.hideFromStatistics,
          icon: icons.hide,
          label: l10n.hideFromStatistics,
        ),
        OptionsMenuEntry(
          action: LibrarySelectionAction.hideFromLibrary,
          icon: icons.hide,
          label: l10n.hideFromLibrary,
        ),
        OptionsMenuEntry(
          action: LibrarySelectionAction.pinOnTop,
          icon: icons.pin,
          label: l10n.pinOnTop,
        ),
      ],
      [
        OptionsMenuEntry(
          action: LibrarySelectionAction.delete,
          icon: icons.delete,
          label: l10n.delete,
          iconColor: AppColors.error,
        ),
      ],
    ];
  }
}
