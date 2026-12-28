import 'dart:async';

import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/library/domain/opened_track.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:alloy/features/player/presentation/audio_output_providers.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/player/presentation/player_panel_provider.dart';
import 'package:alloy/features/player/presentation/track_waveform_provider.dart';
import 'package:alloy/features/player/presentation/widgets/audio_output_dialog.dart';
import 'package:alloy/features/player/presentation/widgets/lyrics_body.dart';
import 'package:alloy/features/player/presentation/widgets/lyrics_options_sheet.dart';
import 'package:alloy/features/player/presentation/widgets/now_playing_actions.dart';
import 'package:alloy/features/player/presentation/widgets/overflow_menu.dart';
import 'package:alloy/features/player/presentation/widgets/queue_sheet.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/cover_accent.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_visual_transition.dart';
import 'package:alloy/shared/widgets/cover_gradient.dart';
import 'package:alloy/shared/widgets/marquee_text.dart';
import 'package:alloy/shared/widgets/no_cover_tile.dart';
import 'package:alloy/shared/widgets/seek_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
// Flutter also exports a RepeatMode; playback has the one that matters here.
import 'package:material_ui/material_ui.dart' hide RepeatMode;

/// Height of the panel header row that holds the close button.
const double _headerHeight = AppSizing.iconButton;

/// Horizontal travel (logical pixels) that switches track when a drag ends.
const double _trackSwipeThreshold = 60;

/// Full-screen now-playing sheet drawn on top of the shell.
///
/// The shell owns the slide: it translates the whole panel from below the
/// screen to full screen. Everything inside is laid out at its expanded size,
/// so the sheet always looks complete while it moves.
class NowPlayingPanel extends ConsumerStatefulWidget {
  /// Creates the panel.
  const new({
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onDragCancel,
    required this.onAction,
    this.favoriteTrackIds = const <String>{},
    this.onToggleFavorite,
    this.onAddToPlaylist,
    super.key,
  });

  /// Vertical drag callbacks forwarded to the shell's controller.
  final GestureDragStartCallback onDragStart;

  /// Vertical drag update callback.
  final GestureDragUpdateCallback onDragUpdate;

  /// Vertical drag end callback.
  final GestureDragEndCallback onDragEnd;

  /// Vertical drag cancel callback.
  final GestureDragCancelCallback onDragCancel;

  /// Ids of the tracks flagged as favorite, injected by the shell.
  final Set<String> favoriteTrackIds;

  /// Flips the favorite flag of the given track.
  final ValueChanged<Track>? onToggleFavorite;

  /// Opens the add-to-playlist sheet for the given track.
  final ValueChanged<Track>? onAddToPlaylist;

  /// Handles the actions of the overflow menu; the shell owns their logic.
  final ValueChanged<NowPlayingMenuAction> onAction;

  @override
  ConsumerState<NowPlayingPanel> createState() => _NowPlayingPanelState();
}

class _NowPlayingPanelState extends ConsumerState<NowPlayingPanel>
    with SingleTickerProviderStateMixin {
  /// Horizontal travel of the finger since the drag started.
  var _dragStartX = 0.0;
  var _dragDeltaX = 0.0;

  /// Whether the panel shows the lyrics instead of the cover and title.
  var _showLyrics = false;

  /// Horizontal offset of the cover while it follows the finger.
  late final AnimationController _coverShift;

  /// Cover already prepared for the next track, so it is only warmed once.
  ArtworkRef? _warmedCover;

  @override
  void initState() {
    super.initState();
    _coverShift = AnimationController.unbounded(vsync: this);
    _warmNextCover(ref.read(playerProvider).value);
  }

  /// Prepares the next track's cover so a track change paints it right away.
  ///
  /// The panel requests the large variant, and decoding it on the change frame
  /// leaves the previous cover on screen for a moment. Resolving the visual
  /// and its image ahead of time keeps the old cover from lingering; when the
  /// change is too fast (a skip) the panel still holds the previous visual
  /// instead of flashing the placeholder.
  void _warmNextCover(PlaybackState? state) {
    final queue = state?.queue;
    final index = state?.queueIndex;
    if (queue == null || index == null || queue.isEmpty) return;
    final cover = queue[(index + 1) % queue.length].artworkRef;
    if (cover == null || cover == _warmedCover) return;
    _warmedCover = cover;
    unawaited(_precacheCover(cover));
  }

  Future<void> _precacheCover(ArtworkRef cover) async {
    try {
      final visual = await ref.read(
        artworkVisualProvider((artworkRef: cover, size: ArtworkSize.large))
            .future,
      );
      if (!mounted || visual == null) return;
      await precacheImage(
        MemoryImage(visual.cover),
        context,
        onError: (_, _) {},
      );
    } on Object {
      // A cover that cannot be prepared is not an error: the panel keeps the
      // previous one until the normal request resolves.
    }
  }

  @override
  void dispose() {
    _coverShift.dispose();
    super.dispose();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _dragStartX = details.globalPosition.dx;
    _dragDeltaX = 0;
    _coverShift.stop();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    _dragDeltaX = details.globalPosition.dx - _dragStartX;
    _coverShift.value = _dragDeltaX;
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final commit = _dragDeltaX.abs() >= _trackSwipeThreshold;
    final direction = _dragDeltaX.sign;
    _settleCover();
    if (!commit) return;
    final notifier = ref.read(playerProvider.notifier);
    unawaited(direction < 0 ? notifier.next() : notifier.previous());
  }

  void _onHorizontalDragCancel() {
    _dragDeltaX = 0;
    _settleCover();
  }

  /// Returns the cover to the centre after a drag.
  void _settleCover() {
    _coverShift.animateTo(
      0,
      duration: AppDurations.playerSwipe,
      curve: Curves.easeOutCubic,
    );
  }

  /// Swaps the cover and title for the lyrics of the loaded track.
  void _toggleLyrics() => setState(() => _showLyrics = !_showLyrics);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerProvider).value;
    ref.listen(playerProvider, (previous, next) => _warmNextCover(next.value));
    final track = state?.track;
    final media = MediaQuery.of(context);
    final safeTop = media.padding.top;
    final safeBottom = media.padding.bottom;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final coverSize =
            (width.clamp(0.0, AppSizing.nowPlayingMaxWidth) - 2 * AppSpacing.xl)
                .clamp(0.0, double.infinity);
        final coverTop = safeTop + _headerHeight + AppSpacing.xxl;
        final coverLeft = (width - coverSize) / 2;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: widget.onDragStart,
          onVerticalDragUpdate: widget.onDragUpdate,
          onVerticalDragEnd: widget.onDragEnd,
          onVerticalDragCancel: widget.onDragCancel,
          onHorizontalDragStart: _onHorizontalDragStart,
          onHorizontalDragUpdate: _onHorizontalDragUpdate,
          onHorizontalDragEnd: _onHorizontalDragEnd,
          onHorizontalDragCancel: _onHorizontalDragCancel,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CoverGradient(artworkRef: track?.artworkRef),
              if (!_showLyrics)
                Positioned(
                  left: coverLeft,
                  top: coverTop,
                  width: coverSize,
                  height: coverSize,
                  child: AnimatedBuilder(
                    animation: _coverShift,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(_coverShift.value, 0),
                      child: child,
                    ),
                    child: _PanelCover(
                      artworkRef: track?.artworkRef,
                      size: coverSize,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(top: safeTop),
                child: _PanelContent(
                  state: state,
                  track: track,
                  coverSize: coverSize,
                  bottomInset: safeBottom,
                  showLyrics: _showLyrics,
                  onToggleLyrics: _toggleLyrics,
                  favoriteTrackIds: widget.favoriteTrackIds,
                  onToggleFavorite: widget.onToggleFavorite,
                  onAddToPlaylist: widget.onAddToPlaylist,
                  onAction: widget.onAction,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Cover of the panel, drawn at the interpolated size.
///
/// The artwork is resolved once at the large variant and only its box changes,
/// so the drag never re-decodes the image frame by frame.
class _PanelCover extends ConsumerStatefulWidget {
  const new({required this.artworkRef, required this.size});

  final ArtworkRef? artworkRef;
  final double size;

  @override
  ConsumerState<_PanelCover> createState() => _PanelCoverState();
}

class _PanelCoverState extends ConsumerState<_PanelCover>
    with ArtworkVisualTransition<_PanelCover> {
  @override
  Widget build(BuildContext context) {
    final reference = widget.artworkRef;
    final visual = reference == null
        ? null
        : watchArtworkVisual((artworkRef: reference, size: ArtworkSize.large));

    return ClipRRect(
      borderRadius: AppRadii.artworkLarge,
      child: SizedBox.square(
        dimension: widget.size,
        child: visual == null
            ? NoCoverTile(size: widget.size)
            : Image.memory(
                visual.cover,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
      ),
    );
  }
}

/// Lyrics drawn while the lyrics action is on.
///
/// The cover disappears and the lines sit directly on the gradient, so there is
/// no extra panel or border around them.
class _PanelLyrics extends StatelessWidget {
  const new({required this.track, required this.accent});

  final Track track;
  final Color accent;

  @override
  Widget build(BuildContext context) =>
      LyricsBody(track: track, accent: accent);
}

/// Header, body and actions of the expanded panel.
///
/// The lyrics take the cover slot; the track info and the transport stay put.
class _PanelContent extends ConsumerStatefulWidget {
  const new({
    required this.state,
    required this.track,
    required this.coverSize,
    required this.bottomInset,
    required this.showLyrics,
    required this.onToggleLyrics,
    required this.favoriteTrackIds,
    required this.onToggleFavorite,
    required this.onAddToPlaylist,
    required this.onAction,
  });

  final PlaybackState? state;
  final Track? track;
  final double coverSize;
  final double bottomInset;
  final bool showLyrics;
  final VoidCallback onToggleLyrics;
  final Set<String> favoriteTrackIds;
  final ValueChanged<Track>? onToggleFavorite;
  final ValueChanged<Track>? onAddToPlaylist;
  final ValueChanged<NowPlayingMenuAction> onAction;

  @override
  ConsumerState<_PanelContent> createState() => _PanelContentState();
}

class _PanelContentState extends ConsumerState<_PanelContent>
    with ArtworkVisualTransition<_PanelContent> {
  /// Entries the overflow menu offers for [track].
  List<NowPlayingMenuAction> _menuActions(Track track) {
    // Opened files have no library row to store favorites, playlists or edits.
    final opened = isOpenedTrack(track);
    return [
      if (!opened) ...[
        NowPlayingMenuAction.toggleFavorite,
        NowPlayingMenuAction.addToPlaylist,
      ],
      NowPlayingMenuAction.addToQueue,
      NowPlayingMenuAction.sleepTimer,
      NowPlayingMenuAction.playbackRate,
      if (track.album?.trim().isNotEmpty ?? false)
        NowPlayingMenuAction.viewAlbum,
      if (track.artist?.trim().isNotEmpty ?? false)
        NowPlayingMenuAction.viewArtist,
      if (!opened) NowPlayingMenuAction.editTrack,
      NowPlayingMenuAction.details,
      NowPlayingMenuAction.equalizer,
      NowPlayingMenuAction.stop,
      NowPlayingMenuAction.deleteFromPhone,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loadedState = widget.state;
    final loadedTrack = widget.track;
    final opened = loadedTrack != null && isOpenedTrack(loadedTrack);
    final reference = loadedTrack?.artworkRef;
    final visual = reference == null
        ? null
        : watchArtworkVisual((artworkRef: reference, size: ArtworkSize.large));
    final accent = CoverAccent.of(context, visual);

    void close() => ref.read(playerPanelProvider).collapse();
    void openLyricsOptions() => unawaited(showLyricsOptionsSheet(context));
    void openAudioOutput() => unawaited(showAudioOutputDialog(context));
    final showsAudioOutput =
        ref.watch(audioOutputModeProvider) != AudioOutputMode.unsupported;

    return Center(
      child: ConstrainedBox(
        key: const ValueKey('now-playing-content'),
        constraints: const BoxConstraints(
          maxWidth: AppSizing.nowPlayingMaxWidth,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.sm + widget.bottomInset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: _headerHeight,
                child: _Header(
                  title: loadedTrack?.album ?? l10n.nowPlaying,
                  onClose: close,
                  onAudioOutput: showsAudioOutput && !widget.showLyrics
                      ? openAudioOutput
                      : null,
                  onLyricsOptions: widget.showLyrics ? openLyricsOptions : null,
                ),
              ),
              Expanded(
                child: loadedState == null || loadedTrack == null
                    ? const SizedBox.shrink()
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // The lyrics take the whole slot of the cover, gaps
                            // included, so only the artwork disappears; the
                            // title below it and the transport never move.
                            if (widget.showLyrics)
                              SizedBox(
                                height: widget.coverSize + 2 * AppSpacing.xxl,
                                child: _PanelLyrics(
                                  track: loadedTrack,
                                  accent: accent,
                                ),
                              )
                            else ...[
                              const SizedBox(height: AppSpacing.xxl),
                              SizedBox(height: widget.coverSize),
                              const SizedBox(height: AppSpacing.xxl),
                            ],
                            _TrackInfo(
                              track: loadedTrack,
                              accent: accent,
                              isPlaying: loadedState.playing,
                              isFavorite:
                                  !opened &&
                                  widget.favoriteTrackIds.contains(
                                    loadedTrack.id,
                                  ),
                              onToggleFavorite:
                                  opened || widget.onToggleFavorite == null
                                  ? null
                                  : () => widget.onToggleFavorite!(loadedTrack),
                              onAddToPlaylist:
                                  opened || widget.onAddToPlaylist == null
                                  ? null
                                  : () => widget.onAddToPlaylist!(loadedTrack),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _PlayerTransport(
                              state: loadedState,
                              track: loadedTrack,
                              accent: accent,
                            ),
                          ],
                        ),
                      ),
              ),
              if (loadedTrack != null) ...[
                const SizedBox(height: AppSpacing.sm),
                NowPlayingActions(
                  actions: _menuActions(loadedTrack),
                  isFavorite:
                      !opened &&
                      widget.favoriteTrackIds.contains(loadedTrack.id),
                  onAction: widget.onAction,
                  onShare: () => context.push('/share', extra: loadedTrack),
                  lyricsSelected: widget.showLyrics,
                  onLyrics: widget.onToggleLyrics,
                  accent: accent,
                  onQueue: () => unawaited(
                    showQueueSheet(
                      context,
                      favoriteTrackIds: widget.favoriteTrackIds,
                      onToggleFavorite: widget.onToggleFavorite,
                      onAddToPlaylist: widget.onAddToPlaylist,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Title and artist of the loaded track, with its playlist actions.
class _TrackInfo extends StatelessWidget {
  const new({
    required this.track,
    required this.accent,
    required this.isPlaying,
    required this.isFavorite,
    this.onToggleFavorite,
    this.onAddToPlaylist,
  });

  final Track track;
  final Color accent;
  final bool isPlaying;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onAddToPlaylist;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              MarqueeText(
                text: track.title,
                isPlaying: isPlaying,
                style: AppTextStyles.playerTitle.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              if (track.artist != null)
                Text(
                  track.artist!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (onAddToPlaylist != null)
          IconButton(
            onPressed: onAddToPlaylist,
            tooltip: l10n.addToPlaylist,
            visualDensity: VisualDensity.compact,
            icon: Icon(context.icons.playlistAdd),
          ),
        if (onToggleFavorite != null)
          IconButton(
            onPressed: onToggleFavorite,
            tooltip: isFavorite ? l10n.unfavorite : l10n.favorite,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isFavorite
                  ? context.icons.favoriteFilled
                  : context.icons.favorite,
              color: isFavorite ? accent : AppColors.textPrimary,
            ),
          ),
      ],
    );
  }
}

/// Seek bar, technical line and playback controls of the loaded track.
///
/// Shared by the default body and the lyrics view, so the transport never
/// moves when the lyrics replace the cover and the title.
class _PlayerTransport extends ConsumerWidget {
  const new({required this.state, required this.track, required this.accent});

  final PlaybackState state;
  final Track track;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(playerProvider.notifier);
    final technical = _technicalLine(l10n, state, track);
    final peaks = ref.watch(trackWaveformProvider(track.sourceItemId)).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SeekBar(
          position: state.position,
          duration: state.duration,
          peaks: peaks,
          playedColor: accent,
          onSeek: (position) => unawaited(notifier.seek(position)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Text(formatTrackDuration(state.position), style: _timeStyle),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  technical ?? '',
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: _timeStyle.copyWith(color: AppColors.textMuted),
                ),
              ),
            ),
            Text(formatTrackDuration(state.duration), style: _timeStyle),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _Controls(state: state, accent: accent),
      ],
    );
  }

  static String? _technicalLine(
    AppLocalizations l10n,
    PlaybackState state,
    Track track,
  ) {
    final parts = <String>[
      if (track.sampleRateHz != null &&
          track.bitrateKbps != null &&
          track.format != null)
        l10n.audioQuality(
          (track.sampleRateHz! / 1000).toStringAsFixed(1),
          '${track.bitrateKbps}',
          track.format!,
        ),
      if (state.queueIndex != null && state.queueLength != null)
        l10n.queuePosition(state.queueIndex! + 1, state.queueLength!),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

class _Controls extends ConsumerWidget {
  const new({required this.state, required this.accent});

  final PlaybackState state;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(playerProvider.notifier);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          onPressed: () => unawaited(notifier.setShuffle(!state.shuffle)),
          tooltip: l10n.shuffle,
          icon: Icon(context.icons.shuffle),
          color: state.shuffle ? accent : AppColors.textSecondary,
        ),
        IconButton(
          onPressed: () => unawaited(notifier.previous()),
          tooltip: l10n.previous,
          icon: Icon(context.icons.previous),
          iconSize: AppSpacing.xxl,
          color: AppColors.textPrimary,
        ),
        IconButton.filled(
          onPressed: () => unawaited(notifier.togglePlayPause()),
          tooltip: state.playing ? l10n.pause : l10n.play,
          icon: Icon(state.playing ? context.icons.pause : context.icons.play),
          iconSize: AppSpacing.xxl,
          style: IconButton.styleFrom(
            fixedSize: const Size.square(AppSizing.nowPlayingPlayButton),
            backgroundColor: accent,
            // Cover colors can be light or dark, so the icon follows their
            // brightness instead of the fixed on-accent token.
            foregroundColor:
                ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
                ? AppColors.textPrimary
                : AppColors.onAccent,
          ),
        ),
        IconButton(
          onPressed: () => unawaited(notifier.next()),
          tooltip: l10n.next,
          icon: Icon(context.icons.next),
          iconSize: AppSpacing.xxl,
          color: AppColors.textPrimary,
        ),
        IconButton(
          onPressed: () =>
              unawaited(notifier.setRepeatMode(_nextRepeat(state.repeatMode))),
          tooltip: _repeatTooltip(l10n, state.repeatMode),
          icon: Icon(
            state.repeatMode == RepeatMode.one
                ? context.icons.repeatOne
                : context.icons.repeat,
          ),
          color: state.repeatMode == RepeatMode.off
              ? AppColors.textSecondary
              : accent,
        ),
      ],
    );
  }

  static RepeatMode _nextRepeat(RepeatMode mode) => switch (mode) {
    RepeatMode.off => RepeatMode.all,
    RepeatMode.all => RepeatMode.one,
    RepeatMode.one => RepeatMode.off,
  };

  static String _repeatTooltip(AppLocalizations l10n, RepeatMode mode) {
    return switch (mode) {
      RepeatMode.off => l10n.repeatOff,
      RepeatMode.all => l10n.repeat,
      RepeatMode.one => l10n.repeatOne,
    };
  }
}

class _Header extends StatelessWidget {
  const new({
    required this.title,
    required this.onClose,
    this.onAudioOutput,
    this.onLyricsOptions,
  });

  final String title;
  final VoidCallback onClose;

  /// Opens the audio output dialog; hidden while null.
  final VoidCallback? onAudioOutput;

  /// Opens the lyrics options; hidden while null.
  final VoidCallback? onLyricsOptions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onAudioOutput = this.onAudioOutput;
    final onLyricsOptions = this.onLyricsOptions;
    final empty = onAudioOutput == null && onLyricsOptions == null;

    return Row(
      children: [
        IconButton(
          onPressed: onClose,
          tooltip: l10n.close,
          color: AppColors.textPrimary,
          icon: Icon(context.icons.collapse),
        ),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.playerHeader.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (onAudioOutput != null)
          IconButton(
            onPressed: onAudioOutput,
            tooltip: l10n.audioOutputTitle,
            color: AppColors.textPrimary,
            icon: Icon(context.icons.speaker),
          ),
        if (onLyricsOptions != null)
          IconButton(
            onPressed: onLyricsOptions,
            tooltip: l10n.lyricsOptions,
            color: AppColors.textPrimary,
            icon: Icon(context.icons.more),
          ),
        if (empty) const SizedBox(width: AppSizing.iconButton),
      ],
    );
  }
}

final TextStyle _timeStyle = AppTextStyles.playerMeta.copyWith(
  color: AppColors.textSecondary,
);
