import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/library/presentation/library_detail_page.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Detail of one album: its cover, title, artist and songs.
class AlbumScreen extends StatelessWidget {
  /// Creates the detail for [album].
  const new({
    required this.album,
    required this.tracks,
    required this.onBack,
    required this.onPlay,
    required this.onShuffleAll,
    required this.onPlayNext,
    required this.onAddToQueue,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Album shown by the screen.
  final Album album;

  /// Whole library; the screen keeps the album's tracks.
  final List<Track> tracks;

  /// Returns to the library tabs.
  final VoidCallback onBack;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts the album's tracks in shuffle mode.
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ordered = sortTracks(albumTracks(tracks, album), TrackSort.album);
    final total = ordered.fold(
      Duration.zero,
      (sum, track) => sum + (track.duration ?? Duration.zero),
    );
    final subtitle = [
      if (album.artist != null) album.artist!,
      l10n.trackCount(ordered.length),
      l10n.durationMinutes(total.inMinutes),
    ].join(' · ');

    return LibraryDetailPage(
      title: album.title,
      onBack: onBack,
      coverArtworkRef: album.artworkRef,
      coverAspectRatio: 1,
      cover: LibraryDetailCover(
        artworkRef: album.artworkRef,
        placeholder: context.icons.track,
        customAspectRatio: 1,
      ),
      header: LibraryDetailHeader(title: album.title, subtitle: subtitle),
      controls: LibraryDetailControls(
        tracks: ordered,
        onPlay: onPlay,
        onShuffleAll: onShuffleAll,
      ),
      list: ordered.isEmpty
          ? SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  l10n.noTracksFound,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          : LibraryTrackSliver(
              tracks: ordered,
              onPlay: onPlay,
              onShuffleAll: onShuffleAll,
              onPlayNext: onPlayNext,
              onAddToQueue: onAddToQueue,
              currentTrackId: currentTrackId,
              isPlaying: isPlaying,
            ),
    );
  }
}
