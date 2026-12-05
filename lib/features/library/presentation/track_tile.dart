import 'dart:async';
import 'dart:math' as math;

import 'package:alloy/core/platform/ringtone_setter.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/add_to_playlist_sheet.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/ringtone_setter_provider.dart';
import 'package:alloy/features/library/presentation/track_details_sheet.dart';
import 'package:alloy/features/library/presentation/track_options_menu.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = Theme.of(context).colorScheme.primary;
    final cover = leading ?? ArtworkImage(artworkRef: track.artworkRef);

    return InkWell(
      onTap: onTap,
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
                    if (track.artist != null)
                      Text(
                        track.artist!,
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
              TrackOptionsMenu(
                track: track,
                onSelected: (action) => _onAction(context, ref, action),
              ),
            ],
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
      case TrackMenuAction.details:
        unawaited(showTrackDetailsSheet(context, track));
      case TrackMenuAction.edit:
        unawaited(context.push('/track-edit', extra: track));
      case TrackMenuAction.share:
        _showNotice(
          ScaffoldMessenger.of(context),
          icon: context.icons.share,
          color: Theme.of(context).colorScheme.primary,
          message: l10n.comingSoon,
        );
      case TrackMenuAction.useAsRingtone:
        unawaited(_setRingtone(context, ref, l10n));
      case TrackMenuAction.hideFromLibrary:
        unawaited(_setHidden(context, ref, l10n, library: true));
      case TrackMenuAction.hideFromStatistics:
        unawaited(_setHidden(context, ref, l10n, library: false));
    }
  }

  /// Hides or shows the track in the library browse or the statistics.
  ///
  /// The messenger is captured before the write: hiding a track removes its
  /// row from the library, so [context] may be gone when the write completes.
  Future<void> _setHidden(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n, {
    required bool library,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final icons = context.icons;
    final accent = Theme.of(context).colorScheme.primary;
    final repository = ref.read(libraryRepositoryProvider);

    final hidden = library
        ? !track.isHiddenFromLibrary
        : !track.isHiddenFromStatistics;
    final result = library
        ? await repository.setTrackHiddenFromLibrary(track.id, hidden)
        : await repository.setTrackHiddenFromStatistics(track.id, hidden);
    if (!messenger.mounted) return;

    final failed = result.failureOrNull != null;
    final message = switch ((library, hidden)) {
      (true, true) => l10n.trackHiddenFromLibrary(track.title),
      (true, false) => l10n.trackShownInLibrary(track.title),
      (false, true) => l10n.trackHiddenFromStatistics(track.title),
      (false, false) => l10n.trackShownInStatistics(track.title),
    };
    _showNotice(
      messenger,
      icon: failed
          ? icons.error
          : hidden
          ? icons.hide
          : icons.check,
      color: accent,
      message: failed ? l10n.error : message,
    );
  }

  /// Makes [track] the system ringtone when the host allows it.
  ///
  /// The messenger is taken before the platform round trip: on Android the
  /// answer can arrive after the user comes back from the settings screen.
  Future<void> _setRingtone(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final icons = context.icons;
    final accent = Theme.of(context).colorScheme.primary;
    final outcome = await ref
        .read(ringtoneSetterProvider)
        .setRingtone(path: track.sourceItemId, title: track.title);
    if (!messenger.mounted) return;

    final (icon, message) = switch (outcome) {
      RingtoneOutcome.applied => (
        icons.ringtone,
        l10n.ringtoneApplied(track.title),
      ),
      RingtoneOutcome.permissionRequired => (
        icons.settings,
        l10n.ringtonePermissionRequired,
      ),
      RingtoneOutcome.unsupported => (icons.error, l10n.ringtoneUnsupported),
      RingtoneOutcome.failed => (icons.error, l10n.error),
    };
    _showNotice(messenger, icon: icon, color: accent, message: message);
  }

  /// Shows a short notice with one leading icon.
  void _showNotice(
    ScaffoldMessengerState messenger, {
    required IconData icon,
    required Color color,
    required String message,
  }) {
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, size: AppSizing.trackMenuIcon, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  /// Opens the album of the track over the albums section.
  void _openAlbum(BuildContext context, WidgetRef ref) {
    final title = track.album?.trim();
    if (title == null || title.isEmpty) return;
    final id = albumKey(artist: track.artist, title: title);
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
    final name = track.artist?.trim();
    if (name == null || name.isEmpty) return;
    final id = artistKey(name);
    final tracks = ref.read(libraryProvider).value ?? const <Track>[];
    Artist? artist;
    for (final candidate in artistsFromTracks(tracks)) {
      if (candidate.id == id) {
        artist = candidate;
        break;
      }
    }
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
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteFromPhone),
        content: Text(
          l10n.deleteFromPhoneConfirm(track.title),
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onAccent,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await ref.read(libraryRepositoryProvider).deleteTracks([
      track,
    ]);
    if (!context.mounted) return;
    if (result.failureOrNull != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.error)));
    }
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
