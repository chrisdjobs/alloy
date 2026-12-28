import 'package:alloy/features/library/domain/opened_track.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/grouped_options_menu.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Actions the three dots of a track row can offer.
enum TrackMenuAction {
  /// Plays the track now.
  play,

  /// Inserts the track right after the current one.
  playNext,

  /// Appends the track to the end of the queue.
  addToQueue,

  /// Adds the track to a custom playlist.
  addToPlaylist,

  /// Flips the favorite flag of the track.
  toggleFavorite,

  /// Opens the album of the track.
  viewAlbum,

  /// Opens the artist of the track.
  viewArtist,

  /// Shares the track.
  share,

  /// Edits the track metadata; not wired yet.
  edit,

  /// Shows the technical details of the track; not wired yet.
  details,

  /// Sets the track as the phone ringtone; not wired yet.
  useAsRingtone,

  /// Hides the track from the library; not wired yet.
  hideFromLibrary,

  /// Hides the track from the statistics; not wired yet.
  hideFromStatistics,

  /// Pins or unpins the track on top of the tracks section.
  pinOnTop,

  /// Deletes the file from the device.
  deleteFromPhone,

  /// Marks the track in the selection mode.
  select,
}

/// Three dots that open the options of [track].
class TrackOptionsMenu extends StatelessWidget {
  /// Creates the button for [track].
  const new({
    required this.track,
    required this.onSelected,
    this.showSelect = true,
    super.key,
  });

  /// Track whose actions are shown.
  final Track track;

  /// Called with the chosen action.
  final ValueChanged<TrackMenuAction> onSelected;

  /// Whether the select row is offered; only the library list can mark rows.
  final bool showSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GroupedOptionsMenuButton<TrackMenuAction>(
      groups: _groups(context, l10n),
      onSelected: onSelected,
    );
  }

  /// Actions grouped by what they change.
  List<List<OptionsMenuEntry<TrackMenuAction>>> _groups(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final icons = context.icons;
    final favorite = track.isFavorite;
    final accent = Theme.of(context).colorScheme.primary;
    // Opened files have no library row to store these changes in.
    final opened = isOpenedTrack(track);

    final groups = [
      [
        OptionsMenuEntry(
          action: TrackMenuAction.play,
          icon: icons.play,
          label: l10n.play,
          iconColor: accent,
        ),
        OptionsMenuEntry(
          action: TrackMenuAction.playNext,
          icon: icons.playNext,
          label: l10n.playNext,
        ),
        OptionsMenuEntry(
          action: TrackMenuAction.addToQueue,
          icon: icons.queue,
          label: l10n.addToQueue,
        ),
      ],
      [
        if (!opened)
          OptionsMenuEntry(
            action: TrackMenuAction.addToPlaylist,
            icon: icons.playlistAdd,
            label: l10n.addToPlaylist,
          ),
        if (!opened)
          OptionsMenuEntry(
            action: TrackMenuAction.toggleFavorite,
            icon: favorite ? icons.favoriteFilled : icons.favorite,
            label: favorite ? l10n.unfavorite : l10n.favorite,
            iconColor: favorite ? accent : null,
          ),
        OptionsMenuEntry(
          action: TrackMenuAction.viewAlbum,
          icon: icons.album,
          label: l10n.viewAlbum,
          enabled: track.album?.trim().isNotEmpty ?? false,
        ),
        OptionsMenuEntry(
          action: TrackMenuAction.viewArtist,
          icon: icons.artist,
          label: l10n.viewArtist,
          enabled: track.artist?.trim().isNotEmpty ?? false,
        ),
      ],
      [
        OptionsMenuEntry(
          action: TrackMenuAction.share,
          icon: icons.share,
          label: l10n.shareSong,
        ),
        if (!opened)
          OptionsMenuEntry(
            action: TrackMenuAction.edit,
            icon: icons.edit,
            label: l10n.editTrack,
          ),
        OptionsMenuEntry(
          action: TrackMenuAction.details,
          icon: icons.details,
          label: l10n.details,
        ),
        if (showSelect)
          OptionsMenuEntry(
            action: TrackMenuAction.select,
            icon: icons.select,
            label: l10n.select,
          ),
      ],
      [
        OptionsMenuEntry(
          action: TrackMenuAction.useAsRingtone,
          icon: icons.ringtone,
          label: l10n.useAsRingtone,
        ),
        if (!opened) ...[
          OptionsMenuEntry(
            action: TrackMenuAction.hideFromLibrary,
            icon: icons.hide,
            label: l10n.hideFromLibrary,
          ),
          OptionsMenuEntry(
            action: TrackMenuAction.hideFromStatistics,
            icon: icons.hide,
            label: l10n.hideFromStatistics,
          ),
          OptionsMenuEntry(
            action: TrackMenuAction.pinOnTop,
            icon: icons.pin,
            label: l10n.pinOnTop,
          ),
        ],
      ],
      [
        OptionsMenuEntry(
          action: TrackMenuAction.deleteFromPhone,
          icon: icons.delete,
          label: l10n.deleteFromPhone,
          iconColor: AppColors.error,
        ),
      ],
    ];
    return [
      for (final group in groups)
        if (group.isNotEmpty) group,
    ];
  }
}
