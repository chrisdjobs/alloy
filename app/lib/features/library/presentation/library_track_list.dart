import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/track_tile.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Plays [tracks] starting at [index].
typedef PlayTracksCallback = void Function(List<Track> tracks, int index);

/// Plays [tracks] in random order.
typedef ShuffleTracksCallback = void Function(List<Track> tracks);

/// Track list shared by the library and its album and artist details.
///
/// The caller orders [tracks]; the list only adds the shuffle-all row on top.
class LibraryTrackList extends StatelessWidget {
  /// Creates the list.
  const new({
    required this.tracks,
    required this.onPlay,
    required this.onShuffleAll,
    required this.onPlayNext,
    required this.onAddToQueue,
    required this.controller,
    this.showDuration = false,
    this.currentTrackId,
    this.isPlaying = false,
    this.selectedIds = const {},
    this.onToggleSelection,
    super.key,
  });

  /// Tracks to draw, already ordered.
  final List<Track> tracks;

  /// Scroll controller wired by the caller's scrollbar.
  final ScrollController controller;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts [tracks] in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Whether every row shows the track length.
  final bool showDuration;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  /// Ids marked in the selection mode.
  final Set<String> selectedIds;

  /// Marks or unmarks a row; null outside the library list.
  final ValueChanged<Track>? onToggleSelection;

  @override
  Widget build(BuildContext context) {
    // Fixed row extents: the sliver then knows every offset up front and never
    // estimates the scroll extent, so fast scrollbar drags and flings over
    // thousands of rows stay cheap instead of correcting themselves frame after
    // frame. The shuffle row keeps its natural height in its own sliver.
    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverToBoxAdapter(
          child: _ShuffleAllRow(onTap: () => onShuffleAll(tracks)),
        ),
        SliverPadding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          sliver: SliverFixedExtentList.builder(
            itemExtent: AppSizing.trackRow,
            itemCount: tracks.length,
            itemBuilder: (context, trackIndex) {
              final track = tracks[trackIndex];
              final toggle = onToggleSelection;
              return TrackTile(
                track: track,
                showDuration: showDuration,
                isCurrent: track.id == currentTrackId,
                isPlaying: isPlaying,
                isSelected: selectedIds.contains(track.id),
                selecting: selectedIds.isNotEmpty,
                onLongPress: toggle == null ? null : () => toggle(track),
                onSelect: toggle == null ? null : () => toggle(track),
                onTap: () {
                  // While a selection is open, a tap marks the row instead of
                  // starting playback.
                  if (toggle != null && selectedIds.isNotEmpty) {
                    toggle(track);
                  } else {
                    onPlay(tracks, trackIndex);
                  }
                },
                onPlayNext: onPlayNext,
                onAddToQueue: onAddToQueue,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Sliver version of [LibraryTrackList] for the library details.
///
/// The detail pages share one scroll view with the cover and controls, so the
/// tracks have to be a sliver instead of a nested list.
class LibraryTrackSliver extends StatelessWidget {
  /// Creates the sliver.
  const new({
    required this.tracks,
    required this.onPlay,
    required this.onShuffleAll,
    required this.onPlayNext,
    required this.onAddToQueue,
    this.showDuration = false,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Tracks to draw, already ordered.
  final List<Track> tracks;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts [tracks] in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Whether every row shows the track length.
  final bool showDuration;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      sliver: SliverList.builder(
        itemCount: tracks.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _ShuffleAllRow(onTap: () => onShuffleAll(tracks));
          }
          final trackIndex = index - 1;
          final track = tracks[trackIndex];
          return TrackTile(
            track: track,
            showDuration: showDuration,
            isCurrent: track.id == currentTrackId,
            isPlaying: isPlaying,
            onTap: () => onPlay(tracks, trackIndex),
            onPlayNext: onPlayNext,
            onAddToQueue: onAddToQueue,
          );
        },
      ),
    );
  }
}

class _ShuffleAllRow extends StatelessWidget {
  const new({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.card,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Row(
            children: [
              Icon(
                context.icons.shuffle,
                color: AppColors.textPrimary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.xl),
              Text(
                l10n.shuffleAll.toUpperCase(),
                style: AppTextStyles.action.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
