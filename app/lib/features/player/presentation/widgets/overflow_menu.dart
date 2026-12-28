import 'dart:math' as math;

import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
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

  /// Shows the technical details of the loaded track.
  details,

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
/// offers what the loaded track can actually do. Consecutive actions that
/// change something different are split by a divider, like the track menu.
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
    final screen = MediaQuery.sizeOf(context);
    final width = math.min(
      screen.width - AppSpacing.page * 2,
      AppSizing.nowPlayingMenuMaxWidth,
    );

    return PopupMenuButton<NowPlayingMenuAction>(
      icon: Icon(context.icons.more),
      tooltip: l10n.moreOptions,
      menuPadding: EdgeInsets.zero,
      // Opening and closing are the whole interaction; the default scale and
      // fade adds a beat between the tap and the action.
      popUpAnimationStyle: AnimationStyle.noAnimation,
      constraints: BoxConstraints.tightFor(width: width),
      onSelected: onAction,
      itemBuilder: (context) => _items(context, l10n),
    );
  }

  /// Rows of the menu, with a divider wherever the kind of action changes.
  List<PopupMenuEntry<NowPlayingMenuAction>> _items(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final items = <PopupMenuEntry<NowPlayingMenuAction>>[];
    NowPlayingMenuAction? previous;
    for (final action in actions) {
      if (previous != null && _group(previous) != _group(action)) {
        items.add(
          const PopupMenuDivider(
            height: AppSizing.trackMenuDividerHeight,
            thickness: 1,
            color: AppColors.outline,
          ),
        );
      }
      items.add(_item(context, l10n, action));
      previous = action;
    }
    return items;
  }

  /// One row of the menu with its glyph, label and color.
  PopupMenuItem<NowPlayingMenuAction> _item(
    BuildContext context,
    AppLocalizations l10n,
    NowPlayingMenuAction action,
  ) {
    final icons = context.icons;
    final accent = Theme.of(context).colorScheme.primary;
    const muted = AppColors.textSecondary;
    final (icon, label, color) = switch (action) {
      NowPlayingMenuAction.toggleFavorite => (
        isFavorite ? icons.favoriteFilled : icons.favorite,
        isFavorite ? l10n.unfavorite : l10n.favorite,
        isFavorite ? accent : muted,
      ),
      NowPlayingMenuAction.addToPlaylist => (
        icons.playlistAdd,
        l10n.addToPlaylist,
        muted,
      ),
      NowPlayingMenuAction.addToQueue => (icons.queue, l10n.addToQueue, muted),
      NowPlayingMenuAction.sleepTimer => (
        icons.sleepTimer,
        l10n.sleepTimer,
        muted,
      ),
      NowPlayingMenuAction.playbackRate => (
        icons.speed,
        l10n.audioSpeedSection,
        muted,
      ),
      NowPlayingMenuAction.viewAlbum => (icons.album, l10n.viewAlbum, muted),
      NowPlayingMenuAction.viewArtist => (icons.artist, l10n.viewArtist, muted),
      NowPlayingMenuAction.editTrack => (icons.edit, l10n.editTrack, muted),
      NowPlayingMenuAction.details => (icons.details, l10n.details, muted),
      NowPlayingMenuAction.equalizer => (
        icons.equalizer,
        l10n.equalizerSection,
        muted,
      ),
      NowPlayingMenuAction.stop => (icons.stop, l10n.stopPlayback, muted),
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
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  /// Kind of change an action makes; rows of different kinds get a divider.
  static int _group(NowPlayingMenuAction action) {
    return switch (action) {
      NowPlayingMenuAction.toggleFavorite ||
      NowPlayingMenuAction.addToPlaylist ||
      NowPlayingMenuAction.addToQueue => 0,
      NowPlayingMenuAction.sleepTimer || NowPlayingMenuAction.playbackRate => 1,
      NowPlayingMenuAction.viewAlbum ||
      NowPlayingMenuAction.viewArtist ||
      NowPlayingMenuAction.editTrack ||
      NowPlayingMenuAction.details => 2,
      NowPlayingMenuAction.equalizer || NowPlayingMenuAction.stop => 3,
      NowPlayingMenuAction.deleteFromPhone => 4,
    };
  }
}
