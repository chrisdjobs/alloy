import 'dart:async';
import 'dart:math' as math;

import 'package:alloy/core/platform/ringtone_setter.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/add_to_playlist_sheet.dart';
import 'package:alloy/features/library/presentation/library_item_actions.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/ringtone_setter_provider.dart';
import 'package:alloy/features/library/presentation/track_details_sheet.dart';
import 'package:alloy/features/library/presentation/track_options_menu.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:alloy/shared/widgets/selection_circle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// One row of the library list.
///
/// [leading] is the artwork slot; it defaults to the track's cover and falls
/// back to the shared no-cover tile.
class TrackTile extends ConsumerWidget {
  /// Creates a row for [track] that calls [onTap] when activated.
  const new({
    required this.track,
    required this.onTap,
    required this.onPlayNext,
    required this.onAddToQueue,
    this.leading,
    this.showDuration = false,
    this.isCurrent = false,
    this.isPlaying = false,
    this.isSelected = false,
    this.selecting = false,
    this.onLongPress,
    this.onSelect,
    super.key,
  });

  /// Track shown in the row.
  final Track track;

  /// Opens the track in the player.
  final VoidCallback onTap;

  /// Inserts the track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends the track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Cover slot; defaults to the track's [ArtworkImage].
  final Widget? leading;

  /// Whether the track length is written before the overflow button.
  final bool showDuration;

  /// Whether this row is the track loaded in the player.
  final bool isCurrent;

  /// Whether the loaded track is playing; only read when [isCurrent].
  final bool isPlaying;

  /// Whether the row is marked in the selection mode.
  final bool isSelected;

  /// Whether the list is in selection mode; the row then shows the selection
  /// circle instead of the options menu.
  final bool selecting;

  /// Starts the selection mode on the row; null outside the library list.
  final VoidCallback? onLongPress;

  /// Marks the row when the select action of the menu is chosen.
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final cover = leading ?? ArtworkImage(artworkRef: track.artworkRef);
    final artist = track.artist?.trim();
    final artistLine = artist == null || artist.isEmpty
        ? l10n.unknownArtist
        : artist;

    return ColoredBox(
      color: isSelected
          ? accent.withValues(alpha: AppColors.selectionTint)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: SizedBox(
            height: AppSizing.trackRow,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: AppRadii.artwork,
                  child: Stack(
                    children: [
                      cover,
                      if (isCurrent)
                        Positioned.fill(
                          child: _PlayingIndicator(playing: isPlaying),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackTitle.copyWith(
                          color: isCurrent ? accent : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        artistLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.trackArtist.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showDuration)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                    child: Text(
                      formatTrackDuration(track.duration),
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                if (selecting)
                  SizedBox(
                    width: kMinInteractiveDimension,
                    child: Center(child: SelectionCircle(selected: isSelected)),
                  )
                else
                  TrackOptionsMenu(
                    track: track,
                    showSelect: onSelect != null,
                    onSelected: (action) => _onAction(context, ref, action),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onAction(BuildContext context, WidgetRef ref, TrackMenuAction action) {
    final l10n = AppLocalizations.of(context);
    switch (action) {
      case TrackMenuAction.play:
        onTap();
      case TrackMenuAction.playNext:
        onPlayNext(track);
      case TrackMenuAction.addToQueue:
        onAddToQueue(track);
      case TrackMenuAction.addToPlaylist:
        unawaited(showAddToPlaylistSheet(context, track));
      case TrackMenuAction.toggleFavorite:
        unawaited(
          ref.read(playlistsProvider.notifier).toggleFavorite(track.id),
        );
      case TrackMenuAction.viewAlbum:
        _openAlbum(context, ref);
      case TrackMenuAction.viewArtist:
        _openArtist(context, ref);
      case TrackMenuAction.deleteFromPhone:
        unawaited(_deleteFromPhone(context, ref, l10n));
      case TrackMenuAction.share:
        unawaited(context.push('/share', extra: track));
      case TrackMenuAction.details:
        unawaited(showTrackDetailsSheet(context, track));
      case TrackMenuAction.edit:
        unawaited(context.push('/track-edit', extra: track));
      case TrackMenuAction.useAsRingtone:
        unawaited(_setRingtone(context, ref, l10n));
      case TrackMenuAction.hideFromLibrary:
        unawaited(_setHidden(context, ref, l10n, library: true));
      case TrackMenuAction.hideFromStatistics:
        unawaited(_setHidden(context, ref, l10n, library: false));
      case TrackMenuAction.pinOnTop:
        unawaited(_togglePin(context, ref, l10n));
      case TrackMenuAction.select:
        onSelect?.call();
    }
  }

  /// Pins or unpins the track; the list moves it to the top.
  Future<void> _togglePin(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final toast = AppToast.of(context, ref);
    final result = await ref
        .read(libraryRepositoryProvider)
        .setTrackPinned(track.id, !track.isPinned);
    if (result.failureOrNull != null) await toast.show(l10n.error);
  }

  /// Hides or shows the track in the library browse or the statistics.
  ///
  /// The toast is captured before the write: hiding a track removes its row
  /// from the library, so [context] may be gone when the write completes.
  Future<void> _setHidden(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n, {
    required bool library,
  }) async {
    final toast = AppToast.of(context, ref);
    final repository = ref.read(libraryRepositoryProvider);

    final hidden = library
        ? !track.isHiddenFromLibrary
        : !track.isHiddenFromStatistics;
    final result = library
        ? await repository.setTrackHiddenFromLibrary(track.id, hidden)
        : await repository.setTrackHiddenFromStatistics(track.id, hidden);

    final failed = result.failureOrNull != null;
    final message = switch ((library, hidden)) {
      (true, true) => l10n.trackHiddenFromLibrary(track.title),
      (true, false) => l10n.trackShownInLibrary(track.title),
      (false, true) => l10n.trackHiddenFromStatistics(track.title),
      (false, false) => l10n.trackShownInStatistics(track.title),
    };
    await toast.show(failed ? l10n.error : message);
  }

  /// Makes [track] the system ringtone when the host allows it.
  ///
  /// The toast is taken before the platform round trip: on Android the answer
  /// can arrive after the user comes back from the settings screen.
  Future<void> _setRingtone(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final toast = AppToast.of(context, ref);
    final outcome = await ref
        .read(ringtoneSetterProvider)
        .setRingtone(path: track.sourceItemId, title: track.title);

    final message = switch (outcome) {
      RingtoneOutcome.applied => l10n.ringtoneApplied(track.title),
      RingtoneOutcome.permissionRequired => l10n.ringtonePermissionRequired,
      RingtoneOutcome.unsupported => l10n.ringtoneUnsupported,
      RingtoneOutcome.failed => l10n.error,
    };
    await toast.show(message);
  }

  /// Opens the album of the track over the albums section.
  void _openAlbum(BuildContext context, WidgetRef ref) {
    final title = track.album?.trim();
    if (title == null || title.isEmpty) return;
    final id = albumKey(
      albumArtist: track.albumArtist,
      artist: track.artist,
      title: title,
    );
    final tracks = ref.read(libraryProvider).value ?? const <Track>[];
    Album? album;
    for (final candidate in albumsFromTracks(tracks)) {
      if (candidate.id == id) {
        album = candidate;
        break;
      }
    }
    if (album == null) return;
    ref.read(libraryTabProvider.notifier).select(LibraryTab.albums);
    ref.read(libraryOpenDetailProvider.notifier).openAlbum(album);
    context.go('/library');
  }

  /// Opens the artist of the track over the artists section.
  void _openArtist(BuildContext context, WidgetRef ref) {
    final tracks = ref.read(libraryProvider).value ?? const <Track>[];
    final options = ref.read(libraryViewOptionsProvider);
    final artist = libraryArtistOfTrack(tracks, track, options);
    if (artist == null) return;
    ref.read(libraryTabProvider.notifier).select(LibraryTab.artists);
    ref.read(libraryOpenDetailProvider.notifier).openArtist(artist);
    context.go('/library');
  }

  /// Asks for confirmation and deletes the file from the device.
  Future<void> _deleteFromPhone(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    return confirmDeleteTracks(
      context,
      ref,
      tracks: [track],
      message: l10n.deleteFromPhoneConfirm(track.title),
    );
  }
}

/// Equalizer drawn over the cover of the track loaded in the player.
///
/// The bars animate only while playback runs; a paused track keeps them still
/// so the row still says which track is loaded.
class _PlayingIndicator extends StatefulWidget {
  const new({required this.playing});

  final bool playing;

  @override
  State<_PlayingIndicator> createState() => _PlayingIndicatorState();
}

class _PlayingIndicatorState extends State<_PlayingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  /// Height of each bar between the shortest and the tallest one while paused.
  static const List<double> _paused = [0.2, 1, 0.45, 0.75];

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(_PlayingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) _syncAnimation();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncAnimation() {
    if (widget.playing) {
      _controller.repeat();
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return ColoredBox(
      color: AppColors.backdropScrim,
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var bar = 0; bar < _paused.length; bar++) _bar(bar, accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(int index, Color accent) {
    final height =
        AppSizing.playingBarMinHeight +
        (AppSizing.playingBarMaxHeight - AppSizing.playingBarMinHeight) *
            _factor(index);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizing.playingBarGap / 2,
      ),
      child: SizedBox(
        width: AppSizing.playingBarWidth,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: accent,
            borderRadius: AppRadii.playingBar,
          ),
        ),
      ),
    );
  }

  double _factor(int index) {
    if (!widget.playing) return _paused[index];
    final wave = math.sin(
      _controller.value * 2 * math.pi + index * math.pi / 3,
    );
    return (wave + 1) / 2;
  }
}
