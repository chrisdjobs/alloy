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
    super.key,
  });

  /// Scroll controller shared with the draggable sheet.
  final ScrollController scrollController;

  /// Ids of the tracks flagged as favorite when the sheet opened.
  final Set<String> favoriteTrackIds;

  /// Flips the favorite flag of a queued track.
  final ValueChanged<Track>? onToggleFavorite;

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
        ),
      ),
    );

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
            child: Text(l10n.queue, style: AppTextStyles.title),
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
    required this.scrollController,
    required this.favoriteTrackIds,
    required this.onToggleFavorite,
  });

  final List<Track> queue;
  final int? index;
  final bool playing;
  final ScrollController scrollController;
  final Set<String> favoriteTrackIds;
  final ValueChanged<Track>? onToggleFavorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          key: ValueKey(track.id),
          index: position,
          track: track,
          current: current,
          playing: current && playing,
          favorite: favoriteTrackIds.contains(track.id),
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
    required this.onTap,
    this.onToggleFavorite,
    super.key,
  });

  final int index;
  final Track track;
  final bool current;
  final bool playing;
  final bool favorite;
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
