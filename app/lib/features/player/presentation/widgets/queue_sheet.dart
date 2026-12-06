import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Height of the queue sheet as a fraction of the screen.
const double _sheetHeightFactor = 0.85;

/// Shows the playback queue over the now-playing screen.
Future<void> showQueueSheet(
  BuildContext context, {
  Set<String> favoriteTrackIds = const <String>{},
  ValueChanged<Track>? onToggleFavorite,
  ValueChanged<Track>? onAddToPlaylist,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: _sheetHeightFactor,
      maxChildSize: _sheetHeightFactor,
      snap: true,
      builder: (context, scrollController) => QueueSheet(
        scrollController: scrollController,
        favoriteTrackIds: favoriteTrackIds,
        onToggleFavorite: onToggleFavorite,
        onAddToPlaylist: onAddToPlaylist,
      ),
    ),
  );
}

/// Tracks loaded in the player, with the current one highlighted.
class QueueSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const new({
    required this.scrollController,
    this.favoriteTrackIds = const <String>{},
    this.onToggleFavorite,
    this.onAddToPlaylist,
    super.key,
  });

  /// Scroll controller shared with the draggable sheet.
  final ScrollController scrollController;

  /// Ids of the tracks flagged as favorite when the sheet opened.
  final Set<String> favoriteTrackIds;

  /// Flips the favorite flag of a queued track.
  final ValueChanged<Track>? onToggleFavorite;

  /// Opens the add-to-playlist sheet for the given track.
  final ValueChanged<Track>? onAddToPlaylist;

  @override
  ConsumerState<QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<QueueSheet> {
  /// The sheet keeps its own copy because it is a route of its own: a change
  /// made here must repaint this list, not only the screen behind it.
  late final Set<String> _favoriteTrackIds = {...widget.favoriteTrackIds};

  void _toggleFavorite(Track track) {
    setState(() {
      if (!_favoriteTrackIds.remove(track.id)) _favoriteTrackIds.add(track.id);
    });
    widget.onToggleFavorite?.call(track);
  }

  /// Track highlighted in the list, or null while the index is unknown.
  Track? _currentTrack(List<Track> queue, int? index) {
    if (index == null || index < 0 || index >= queue.length) return null;
    return queue[index];
  }

  /// "471 tracks · 27h 19min" for the queue header.
  String _summary(AppLocalizations l10n, List<Track> queue) {
    var totalMs = 0;
    for (final track in queue) {
      totalMs += track.durationMs ?? 0;
    }
    return '${l10n.trackCount(queue.length)} · '
        '${formatTotalDuration(Duration(milliseconds: totalMs))}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Only what the list paints: the position ticks several times a second and
    // must not rebuild the sheet (and the reorder animation) with them.
    final view = ref.watch(
      playerProvider.select(
        (playback) => (
          loading: playback is AsyncLoading,
          failed: playback is AsyncError,
          queue: playback.value?.queue ?? const <Track>[],
          index: playback.value?.queueIndex,
          playing: playback.value?.playing ?? false,
          shuffle: playback.value?.shuffle ?? false,
        ),
      ),
    );
    final currentTrack = _currentTrack(view.queue, view.index);

    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.queue, style: AppTextStyles.title),
                if (view.queue.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _summary(l10n, view.queue),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.trackArtist.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed:
                            currentTrack == null ||
                                widget.onAddToPlaylist == null
                            ? null
                            : () => widget.onAddToPlaylist!(currentTrack),
                        tooltip: l10n.addToPlaylist,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(context.icons.playlistAdd),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: () {
              if (view.failed) {
                return Center(
                  child: Text(
                    l10n.error,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }
              if (view.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (view.queue.isEmpty) return const _EmptyQueue();
              return _QueueList(
                queue: view.queue,
                index: view.index,
                playing: view.playing,
                reorderable: !view.shuffle,
                scrollController: widget.scrollController,
                favoriteTrackIds: _favoriteTrackIds,
                onToggleFavorite: _toggleFavorite,
              );
            }(),
          ),
        ],
      ),
    );
  }
}

class _QueueList extends ConsumerWidget {
  const new({
    required this.queue,
    required this.index,
    required this.playing,
    required this.reorderable,
    required this.scrollController,
    required this.favoriteTrackIds,
    required this.onToggleFavorite,
  });

  final List<Track> queue;
  final int? index;
  final bool playing;

  /// Whether rows can be dragged; a shuffled queue cannot.
  final bool reorderable;
  final ScrollController scrollController;
  final Set<String> favoriteTrackIds;
  final ValueChanged<Track>? onToggleFavorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A queue can legitimately hold the same track twice (a playlist may
    // repeat it), and the reorderable list needs a unique key per row: the
    // second copy gets an occurrence suffix instead of sharing the first key.
    final occurrences = <String, int>{};
    final rowKeys = <Key>[];
    for (final track in queue) {
      final count = occurrences.update(
        track.id,
        (seen) => seen + 1,
        ifAbsent: () => 0,
      );
      rowKeys.add(ValueKey(count == 0 ? track.id : '${track.id}#$count'));
    }
    return ReorderableListView.builder(
      scrollController: scrollController,
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      itemCount: queue.length,
      buildDefaultDragHandles: false,
      proxyDecorator: _rowProxy,
      onReorderItem: (oldIndex, newIndex) =>
          ref.read(playerProvider.notifier).reorderQueue(oldIndex, newIndex),
      itemBuilder: (context, position) {
        final track = queue[position];
        final current = position == index;
        return _QueueRow(
          key: rowKeys[position],
          index: position,
          track: track,
          current: current,
          playing: current && playing,
          favorite: favoriteTrackIds.contains(track.id),
          showDragHandle: reorderable,
          onToggleFavorite: onToggleFavorite == null
              ? null
              : () => onToggleFavorite!(track),
          onTap: () =>
              ref.read(playerProvider.notifier).playQueueItem(position),
        );
      },
    );
  }
}

/// Keeps the dragged row looking like itself.
///
/// The default decorator wraps it in an elevated [Material] with a surface
/// colour, so the row flashes lighter while it is dragged and hides the rows
/// it flies over. A transparent [Material] keeps the ink and the exact look.
Widget _rowProxy(Widget child, int index, Animation<double> animation) {
  return Material(type: MaterialType.transparency, child: child);
}

class _QueueRow extends StatelessWidget {
  const new({
    required this.index,
    required this.track,
    required this.current,
    required this.playing,
    required this.favorite,
    required this.showDragHandle,
    required this.onTap,
    this.onToggleFavorite,
    super.key,
  });

  final int index;
  final Track track;
  final bool current;
  final bool playing;
  final bool favorite;
  final bool showDragHandle;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final duration = track.duration;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            ArtworkImage(artworkRef: track.artworkRef),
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
                      color: current ? accent : AppColors.textPrimary,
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
            if (current) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(
                playing ? context.icons.pause : context.icons.play,
                color: accent,
                size: AppSpacing.lg,
              ),
            ] else if (duration != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatTrackDuration(duration),
                style: AppTextStyles.trackArtist.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.sm),
            if (onToggleFavorite != null)
              IconButton(
                onPressed: onToggleFavorite,
                tooltip: favorite ? l10n.unfavorite : l10n.favorite,
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: Icon(
                  favorite
                      ? context.icons.favoriteFilled
                      : context.icons.favorite,
                  color: favorite ? accent : AppColors.textMuted,
                ),
              ),
            if (showDragHandle)
              ReorderableDragStartListener(
                index: index,
                child: Icon(
                  context.icons.dragHandle,
                  color: AppColors.textMuted,
                  size: AppSpacing.lg,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyQueue extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Text(
        l10n.queueEmpty,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}
