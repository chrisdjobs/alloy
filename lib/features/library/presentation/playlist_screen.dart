import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_detail_page.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/playlist_cover_collage.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/track_tile.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Detail of one playlist: cover, name, total length and its tracks.
class PlaylistScreen extends ConsumerWidget {
  /// Creates the detail for [playlist].
  const new({
    required this.playlist,
    required this.onBack,
    required this.onPlay,
    required this.onShuffleAll,
    required this.onPlayNext,
    required this.onAddToQueue,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Playlist shown by the screen.
  final Playlist playlist;

  /// Returns to the library tabs.
  final VoidCallback onBack;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts the playlist in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tracks = ref.watch(playlistTracksProvider(playlist.id));
    final list = tracks.value;
    final favorites = playlist.kind == PlaylistKind.favorites;
    final primaryCover = list == null || list.isEmpty
        ? playlist.artworkRef
        : list.first.artworkRef;
    final name = favorites ? l10n.favorites : playlist.name;
    final total = list?.fold(
      Duration.zero,
      (sum, track) => sum + (track.duration ?? Duration.zero),
    );
    final subtitle = total == null
        ? l10n.trackCount(playlist.trackCount)
        : '${l10n.trackCount(list!.length)} · '
              '${l10n.durationMinutes(total.inMinutes)}';

    // Distinct covers of the playlist tracks shape the rectangular collage.
    final covers = _distinctCovers(list);

    return LibraryDetailPage(
      title: name,
      onBack: onBack,
      coverArtworkRef: primaryCover,
      cover: covers.length >= 2
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: PlaylistCoverCollage(artworks: covers),
            )
          : LibraryDetailCover(
              artworkRef: primaryCover,
              placeholder: favorites
                  ? context.icons.favoriteFilled
                  : context.icons.track,
            ),
      header: LibraryDetailHeader(title: name, subtitle: subtitle),
      controls: LibraryDetailControls(
        tracks: list,
        onPlay: onPlay,
        onShuffleAll: onShuffleAll,
      ),
      list: _tracks(context, tracks),
    );
  }

  /// Up to six distinct covers of the playlist tracks, in track order.
  List<ArtworkRef> _distinctCovers(List<Track>? tracks) {
    final covers = <ArtworkRef>[];
    if (tracks == null) return covers;
    for (final track in tracks) {
      final artwork = track.artworkRef;
      if (artwork == null || covers.contains(artwork)) continue;
      covers.add(artwork);
      if (covers.length == 6) break;
    }
    return covers;
  }

  Widget _tracks(BuildContext context, AsyncValue<List<Track>> tracks) {
    final l10n = AppLocalizations.of(context);

    return switch (tracks) {
      AsyncValue(hasError: true) => SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            l10n.error,
            style: AppTextStyles.body.copyWith(color: AppColors.error),
          ),
        ),
      ),
      AsyncValue(:final value?) when value.isEmpty => SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Text(
            l10n.playlistEmpty,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ),
      AsyncValue(:final value?) => SliverPadding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        sliver: SliverList.builder(
          itemCount: value.length,
          itemBuilder: (context, index) {
            final track = value[index];
            return TrackTile(
              track: track,
              isCurrent: track.id == currentTrackId,
              isPlaying: isPlaying,
              onTap: () => onPlay(value, index),
              onPlayNext: onPlayNext,
              onAddToQueue: onAddToQueue,
            );
          },
        ),
      ),
      _ => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}
