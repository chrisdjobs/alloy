import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Actions the now-playing overflow menu can offer.
enum NowPlayingMenuAction {
  /// Flips the favorite flag of the loaded track.
  toggleFavorite,

  /// Adds the loaded track to a custom playlist.
  addToPlaylist,

  /// Appends the loaded track to the end of the queue.
  addToQueue,

  /// Picks when playback should stop.
  sleepTimer,

  /// Opens the playback speed and pitch sheet.
  playbackRate,

  /// Opens the album of the loaded track.
  viewAlbum,

  /// Opens the artist of the loaded track.
  viewArtist,

  /// Edits the metadata of the loaded track.
  editTrack,

  /// Opens the equalizer.
  equalizer,

  /// Stops playback.
  stop,

  /// Deletes the file from the device.
  deleteFromPhone,
}

/// Secondary actions of the now-playing screen.
///
/// [actions] lists the entries to draw and in which order, so the player only
/// offers what the loaded track can actually do.
class NowPlayingOverflowMenu extends StatelessWidget {
  /// Creates the menu.
  const new({
    required this.actions,
    required this.isFavorite,
    required this.onAction,
    super.key,
  });

  /// Entries of the menu, top to bottom.
  final List<NowPlayingMenuAction> actions;

  /// Whether the loaded track is a favorite; picks its label and glyph.
  final bool isFavorite;

  /// Called with the chosen action.
  final ValueChanged<NowPlayingMenuAction> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<NowPlayingMenuAction>(
      icon: Icon(context.icons.more),
      tooltip: l10n.moreOptions,
      onSelected: onAction,
      itemBuilder: (context) => [
        for (final action in actions) ...[
          // The destructive action is set apart from the rest.
          if (action == NowPlayingMenuAction.deleteFromPhone)
            const PopupMenuDivider(),
          _item(context, l10n, action),
        ],
      ],
    );
  }

  /// One row of the menu with its glyph, label and color.
  PopupMenuItem<NowPlayingMenuAction> _item(
    BuildContext context,
    AppLocalizations l10n,
    NowPlayingMenuAction action,
  ) {
    final icons = context.icons;
    final accent = Theme.of(context).colorScheme.primary;
    final (icon, label, color) = switch (action) {
      NowPlayingMenuAction.toggleFavorite => (
        isFavorite ? icons.favoriteFilled : icons.favorite,
        isFavorite ? l10n.unfavorite : l10n.favorite,
        accent,
      ),
      NowPlayingMenuAction.addToPlaylist => (
        icons.playlistAdd,
        l10n.addToPlaylist,
        accent,
      ),
      NowPlayingMenuAction.addToQueue => (icons.queue, l10n.addToQueue, accent),
      NowPlayingMenuAction.sleepTimer => (
        icons.sleepTimer,
        l10n.sleepTimer,
        accent,
      ),
      NowPlayingMenuAction.playbackRate => (
        icons.speed,
        l10n.audioSpeedSection,
        accent,
      ),
      NowPlayingMenuAction.viewAlbum => (icons.album, l10n.viewAlbum, accent),
      NowPlayingMenuAction.viewArtist => (
        icons.artist,
        l10n.viewArtist,
        accent,
      ),
      NowPlayingMenuAction.editTrack => (icons.edit, l10n.editTrack, accent),
      NowPlayingMenuAction.equalizer => (
        icons.equalizer,
        l10n.equalizerSection,
        accent,
      ),
      NowPlayingMenuAction.stop => (icons.stop, l10n.stopPlayback, accent),
      NowPlayingMenuAction.deleteFromPhone => (
        icons.delete,
        l10n.deleteFromPhone,
        AppColors.error,
      ),
    };

    return PopupMenuItem(
      value: action,
      child: Row(
        children: [
          Icon(icon, size: AppSizing.trackMenuIcon, color: color),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
