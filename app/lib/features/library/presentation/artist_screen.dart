import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_detail_page.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:material_ui/material_ui.dart';

/// Detail of one artist: its cover, name and albums.
class ArtistScreen extends StatelessWidget {
  /// Creates the detail for [artist].
  const new({
    required this.artist,
    required this.tracks,
    required this.options,
    required this.onBack,
    required this.onPlay,
    required this.onShuffleAll,
    required this.onPlayNext,
    required this.onAddToQueue,
    required this.onOpenAlbum,
    super.key,
  });

  /// Artist shown by the screen.
  final Artist artist;

  /// Whole library; the screen keeps the artist's tracks and albums.
  final List<Track> tracks;

  /// Library options that pick how tracks are credited to the artist.
  final LibraryViewOptions options;

  /// Returns to the library tabs.
  final VoidCallback onBack;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts the artist's tracks in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Opens the detail of one of the artist's albums.
  final ValueChanged<Album> onOpenAlbum;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tracksOfArtist = libraryArtistTracks(tracks, artist, options);
    final albums = albumsFromTracks(tracksOfArtist);

    return LibraryDetailPage(
      title: artist.name,
      onBack: onBack,
      coverArtworkRef: artist.artworkRef,
      coverAspectRatio: 1,
      cover: LibraryDetailCover(
        artworkRef: artist.artworkRef,
        placeholder: context.icons.track,
        customAspectRatio: 1,
      ),
      header: LibraryDetailHeader(
        title: artist.name,
        subtitle: l10n.albumCount(albums.length),
      ),
      controls: LibraryDetailControls(
        tracks: tracksOfArtist,
        onPlay: onPlay,
        onShuffleAll: onShuffleAll,
      ),
      list: albums.isEmpty
          ? SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  l10n.albumCount(0),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          : SliverPadding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              sliver: SliverList.builder(
                itemCount: albums.length,
                itemBuilder: (context, index) {
                  final album = albums[index];
                  return _AlbumRow(
                    album: album,
                    onTap: () => onOpenAlbum(album),
                  );
                },
              ),
            ),
    );
  }
}

class _AlbumRow extends StatelessWidget {
  const new({required this.album, required this.onTap});

  final Album album;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: SizedBox(
          height: AppSizing.trackRow,
          child: Row(
            children: [
              ArtworkImage(artworkRef: album.artworkRef),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      album.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackTitle.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      l10n.trackCount(album.trackCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(context.icons.forward, color: AppColors.textMuted, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
