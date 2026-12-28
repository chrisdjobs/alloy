import 'dart:async';

import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/player/domain/playback_state.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/cover_accent.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:alloy/shared/widgets/artwork_visual_transition.dart';
import 'package:alloy/shared/widgets/cover_backdrop.dart';
import 'package:alloy/shared/widgets/marquee_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Compact player pinned to the bottom of the shell.
///
/// Hidden while nothing is loaded, so the shell keeps its full height.
class MiniPlayer extends ConsumerWidget {
  /// Creates the mini-player.
  ///
  /// [leading] and [backdrop] are slots for the artwork pipeline: they default
  /// to the track's cover thumbnail and an accent-tinted placeholder.
  ///
  /// [onOpen] receives a tap anywhere outside the buttons; the shell opens the
  /// now-playing panel from it.
  ///
  /// [isFavorite] and the two playlist callbacks are injected by the shell so
  /// the player feature never reads the library or playlists features.
  const new({
    this.leading,
    this.backdrop,
    this.onOpen,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.onAddToPlaylist,
    super.key,
  });

  /// Cover slot on the left of the bar.
  final Widget? leading;

  /// Background slot behind the whole bar.
  final Widget? backdrop;

  /// Called when the bar itself (not one of its buttons) is tapped.
  final VoidCallback? onOpen;

  /// Whether the loaded track is flagged as favorite.
  final bool isFavorite;

  /// Flips the favorite flag of the loaded track.
  final VoidCallback? onToggleFavorite;

  /// Opens the add-to-playlist sheet for the loaded track.
  final VoidCallback? onAddToPlaylist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(playerProvider);

    return switch (playback) {
      AsyncValue<PlaybackState>(hasError: true) => _ErrorBar(
        onRetry: () => ref.invalidate(playerProvider),
      ),
      AsyncValue<PlaybackState>(:final value?) when value.track != null =>
        _PlayerBar(
          state: value,
          leading: leading,
          backdrop: backdrop,
          onOpen: onOpen,
          isFavorite: isFavorite,
          onToggleFavorite: onToggleFavorite,
          onAddToPlaylist: onAddToPlaylist,
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// Horizontal travel (logical pixels) that switches track when a drag ends.
const double _miniSwipeThreshold = 60;

/// How much the title and artist fade out at the swipe threshold.
const double _miniSwipeFade = 0.6;

/// How far the title and artist follow the finger, as a fraction of the drag.
const double _miniSwipeDrift = 0.25;

class _PlayerBar extends ConsumerStatefulWidget {
  const new({
    required this.state,
    required this.leading,
    required this.backdrop,
    required this.onOpen,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onAddToPlaylist,
  });

  final PlaybackState state;
  final Widget? leading;
  final Widget? backdrop;
  final VoidCallback? onOpen;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onAddToPlaylist;

  @override
  ConsumerState<_PlayerBar> createState() => _PlayerBarState();
}

class _PlayerBarState extends ConsumerState<_PlayerBar>
    with SingleTickerProviderStateMixin, ArtworkVisualTransition<_PlayerBar> {
  /// Horizontal travel of the finger since the drag started.
  var _dragStartX = 0.0;
  var _dragDeltaX = 0.0;

  /// Horizontal offset of the text while it follows the finger.
  late final AnimationController _shift;

  @override
  void initState() {
    super.initState();
    _shift = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    _shift.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    _dragStartX = details.globalPosition.dx;
    _dragDeltaX = 0;
    _shift.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDeltaX = details.globalPosition.dx - _dragStartX;
    _shift.value = _dragDeltaX;
  }

  void _onDragEnd(DragEndDetails details) {
    final commit = _dragDeltaX.abs() >= _miniSwipeThreshold;
    final direction = _dragDeltaX.sign;
    _settle();
    if (!commit) return;
    final notifier = ref.read(playerProvider.notifier);
    unawaited(direction < 0 ? notifier.next() : notifier.previous());
  }

  void _onDragCancel() {
    _dragDeltaX = 0;
    _settle();
  }

  /// Returns the text to its resting position after a drag.
  void _settle() {
    _shift.animateTo(
      0,
      duration: AppDurations.playerSwipe,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(playerProvider.notifier);
    final track = widget.state.track!;
    final artworkRef = track.artworkRef;
    // Same cover accent as the now-playing screen, so both player surfaces
    // paint the track in the same color. The previous accent is kept while
    // the next cover loads, so the bar never flashes the theme accent.
    final visual = artworkRef == null
        ? null
        : watchArtworkVisual((artworkRef: artworkRef, size: ArtworkSize.small));
    final accent = CoverAccent.of(context, visual);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onOpen,
      onHorizontalDragStart: _onDragStart,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _onDragCancel,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: ClipRRect(
          borderRadius: AppRadii.cardLarge,
          child: Stack(
            children: [
              Positioned.fill(
                child:
                    widget.backdrop ??
                    CoverBackdrop(
                      artworkRef: track.artworkRef,
                      fallback: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              accent.withValues(alpha: 0.16),
                              AppColors.surfaceHigh,
                            ],
                          ),
                        ),
                      ),
                    ),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: widget.onOpen,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.sm,
                          AppSpacing.sm,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            widget.leading ??
                                ArtworkImage(
                                  artworkRef: track.artworkRef,
                                  size: AppSizing.coverMiniPlayer,
                                ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AnimatedBuilder(
                                animation: _shift,
                                builder: (context, child) {
                                  final progress =
                                      (_shift.value.abs() / _miniSwipeThreshold)
                                          .clamp(0.0, 1.0);
                                  return Opacity(
                                    opacity: 1 - _miniSwipeFade * progress,
                                    child: Transform.translate(
                                      offset: Offset(
                                        _shift.value * _miniSwipeDrift,
                                        0,
                                      ),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    MarqueeText(
                                      text: track.title,
                                      isPlaying: widget.state.playing,
                                      style: AppTextStyles.trackTitle.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if (track.artist != null)
                                      Text(
                                        track.artist!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.trackArtist
                                            .copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            if (widget.onToggleFavorite != null)
                              IconButton(
                                onPressed: widget.onToggleFavorite,
                                tooltip: widget.isFavorite
                                    ? l10n.unfavorite
                                    : l10n.favorite,
                                visualDensity: VisualDensity.compact,
                                iconSize: 20,
                                icon: Icon(
                                  widget.isFavorite
                                      ? context.icons.favoriteFilled
                                      : context.icons.favorite,
                                  color: widget.isFavorite ? accent : null,
                                ),
                              ),
                            if (widget.onAddToPlaylist != null)
                              IconButton(
                                onPressed: widget.onAddToPlaylist,
                                tooltip: l10n.addToPlaylist,
                                visualDensity: VisualDensity.compact,
                                iconSize: 20,
                                icon: Icon(context.icons.playlistAdd),
                              ),
                            IconButton(
                              onPressed: () async {
                                await notifier.togglePlayPause();
                              },
                              tooltip: widget.state.playing
                                  ? l10n.pause
                                  : l10n.play,
                              icon: Icon(
                                widget.state.playing
                                    ? context.icons.pause
                                    : context.icons.play,
                                color: accent,
                              ),
                            ),
                            IconButton(
                              onPressed: () async {
                                await notifier.next();
                              },
                              tooltip: l10n.next,
                              icon: Icon(
                                context.icons.next,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 2,
                        child: LinearProgressIndicator(
                          value: _progress(widget.state),
                          backgroundColor: Colors.transparent,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _progress(PlaybackState state) {
    final duration = state.duration;
    if (duration == null || duration.inMilliseconds <= 0) return 0;
    return (state.position.inMilliseconds / duration.inMilliseconds).clamp(
      0.0,
      1.0,
    );
  }
}

class _ErrorBar extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      color: AppColors.surfaceHigh,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(context.icons.error, color: AppColors.error, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.error,
              style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}
