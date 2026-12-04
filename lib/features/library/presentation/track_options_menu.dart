import 'dart:math' as math;

import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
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

  /// Shares the track; not wired yet.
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

  /// Deletes the file from the device.
  deleteFromPhone,
}

/// Three dots that open the options of [track].
///
/// The actions are grouped with dividers and the menu caps its height, so a
/// long list scrolls instead of running past the edge of the screen. While
/// more actions wait below, a chevron fades in over the last visible row.
class TrackOptionsMenu extends StatelessWidget {
  /// Creates the button for [track].
  const new({required this.track, required this.onSelected, super.key});

  /// Track whose actions are shown.
  final Track track;

  /// Called with the chosen action.
  final ValueChanged<TrackMenuAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final groups = _groups(context, l10n);
    final screen = MediaQuery.sizeOf(context);
    final maxHeight = screen.height * AppSizing.trackMenuMaxHeightFactor;
    final width = math.min(
      screen.width - AppSpacing.page * 2,
      AppSizing.trackMenuMaxWidth,
    );
    final contentHeight = _contentHeight(groups);
    final menuHeight = math.min(contentHeight, maxHeight);

    return PopupMenuButton<TrackMenuAction>(
      icon: Icon(context.icons.more),
      tooltip: l10n.moreOptions,
      menuPadding: EdgeInsets.zero,
      // Opening and closing are the whole interaction; the default scale and
      // fade adds a beat between the tap and the action.
      popUpAnimationStyle: AnimationStyle.noAnimation,
      onSelected: onSelected,
      itemBuilder: (context) => [
        _TrackMenuBody(
          groups: groups,
          width: width,
          height: menuHeight,
          showScrollHint: contentHeight > maxHeight,
        ),
      ],
    );
  }

  /// Actions grouped by what they change.
  List<List<_TrackMenuEntry>> _groups(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final icons = context.icons;
    final favorite = track.isFavorite;
    final accent = Theme.of(context).colorScheme.primary;

    return [
      [
        _TrackMenuEntry(
          action: TrackMenuAction.play,
          icon: icons.play,
          label: l10n.play,
          iconColor: accent,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.playNext,
          icon: icons.playNext,
          label: l10n.playNext,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.addToQueue,
          icon: icons.queue,
          label: l10n.addToQueue,
        ),
      ],
      [
        _TrackMenuEntry(
          action: TrackMenuAction.addToPlaylist,
          icon: icons.playlistAdd,
          label: l10n.addToPlaylist,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.toggleFavorite,
          icon: favorite ? icons.favoriteFilled : icons.favorite,
          label: favorite ? l10n.unfavorite : l10n.favorite,
          iconColor: favorite ? accent : null,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.viewAlbum,
          icon: icons.album,
          label: l10n.viewAlbum,
          enabled: track.album?.trim().isNotEmpty ?? false,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.viewArtist,
          icon: icons.artist,
          label: l10n.viewArtist,
          enabled: track.artist?.trim().isNotEmpty ?? false,
        ),
      ],
      [
        _TrackMenuEntry(
          action: TrackMenuAction.share,
          icon: icons.share,
          label: l10n.shareSong,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.edit,
          icon: icons.edit,
          label: l10n.editTrack,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.details,
          icon: icons.details,
          label: l10n.details,
        ),
      ],
      [
        _TrackMenuEntry(
          action: TrackMenuAction.useAsRingtone,
          icon: icons.ringtone,
          label: l10n.useAsRingtone,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.hideFromLibrary,
          icon: icons.hide,
          label: l10n.hideFromLibrary,
        ),
        _TrackMenuEntry(
          action: TrackMenuAction.hideFromStatistics,
          icon: icons.hide,
          label: l10n.hideFromStatistics,
        ),
      ],
      [
        _TrackMenuEntry(
          action: TrackMenuAction.deleteFromPhone,
          icon: icons.delete,
          label: l10n.deleteFromPhone,
          iconColor: AppColors.error,
        ),
      ],
    ];
  }

  /// Height the whole menu needs when nothing is cut off.
  double _contentHeight(List<List<_TrackMenuEntry>> groups) {
    final items = groups.fold(0, (sum, group) => sum + group.length);
    final dividers = groups.length - 1;
    return items * kMinInteractiveDimension +
        dividers * AppSizing.trackMenuDividerHeight;
  }
}

/// One grouped, scrollable body of the track options menu.
///
/// A single entry keeps the chevron pinned to the bottom edge of the menu,
/// which a standard item list cannot do.
class _TrackMenuBody extends PopupMenuEntry<TrackMenuAction> {
  const new({
    required this.groups,
    required this.width,
    required this.height,
    required this.showScrollHint,
  });

  final List<List<_TrackMenuEntry>> groups;
  final double width;

  @override
  final double height;

  final bool showScrollHint;

  @override
  bool represents(TrackMenuAction? value) => false;

  @override
  State<_TrackMenuBody> createState() => _TrackMenuBodyState();
}

class _TrackMenuBodyState extends State<_TrackMenuBody> {
  final _controller = ScrollController();
  var _atEnd = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncEnd);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Hides the chevron once the last action is on screen.
  void _syncEnd() {
    if (!_controller.hasClients) return;
    final atEnd = _controller.position.extentAfter <= 1;
    if (atEnd != _atEnd) setState(() => _atEnd = atEnd);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        children: [
          ListView(
            controller: _controller,
            padding: EdgeInsets.zero,
            children: [
              for (final (index, group) in widget.groups.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: AppSizing.trackMenuDividerHeight,
                    thickness: 1,
                    color: AppColors.outline,
                  ),
                for (final entry in group)
                  _TrackMenuRow(
                    entry: entry,
                    onTap: () => Navigator.of(context).pop(entry.action),
                  ),
              ],
            ],
          ),
          if (widget.showScrollHint && !_atEnd)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.surfaceTransparent, AppColors.surface],
                    ),
                  ),
                  child: SizedBox(
                    height: AppSizing.trackMenuHintHeight,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Icon(
                        context.icons.collapse,
                        size: AppSizing.trackMenuIcon,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One row of the menu.
class _TrackMenuRow extends StatelessWidget {
  const new({required this.entry, required this.onTap});

  final _TrackMenuEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = entry.enabled;
    final iconColor = enabled
        ? (entry.iconColor ?? AppColors.textSecondary)
        : AppColors.textMuted;
    final labelColor = enabled ? AppColors.textPrimary : AppColors.textMuted;

    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: SizedBox(
          height: kMinInteractiveDimension,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  entry.icon,
                  size: AppSizing.trackMenuIcon,
                  color: iconColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(color: labelColor),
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

/// Action, glyph and label of one menu row.
final class _TrackMenuEntry {
  const new({
    required this.action,
    required this.icon,
    required this.label,
    this.iconColor,
    this.enabled = true,
  });

  final TrackMenuAction action;
  final IconData icon;
  final String label;
  final Color? iconColor;
  final bool enabled;
}
