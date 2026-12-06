import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/library_search.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/track_tile.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:material_ui/material_ui.dart';

/// Search results grouped under Tracks, Albums and Artists.
class SearchResultsView extends StatelessWidget {
  /// Creates the view for [results].
  const new({
    required this.results,
    required this.onPlay,
    required this.onPlayNext,
    required this.onAddToQueue,
    required this.onOpenAlbum,
    required this.onOpenArtist,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Matches to draw.
  final LibrarySearchResults results;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Inserts a track right after the current one.
  final ValueChanged<Track> onPlayNext;

  /// Appends a track to the end of the queue.
  final ValueChanged<Track> onAddToQueue;

  /// Opens the detail of an album.
  final ValueChanged<Album> onOpenAlbum;

  /// Opens the detail of an artist.
  final ValueChanged<Artist> onOpenArtist;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) return const _NoResults();
    final l10n = AppLocalizations.of(context);

    return CustomScrollView(
      slivers: [
        if (results.tracks.isNotEmpty) ...[
          SliverToBoxAdapter(child: _SectionTitle(title: l10n.libraryTracks)),
          SliverList.builder(
            itemCount: results.tracks.length,
            itemBuilder: (context, index) {
              final track = results.tracks[index];
              return TrackTile(
                track: track,
                isCurrent: track.id == currentTrackId,
                isPlaying: isPlaying,
                onTap: () => onPlay(results.tracks, index),
                onPlayNext: onPlayNext,
                onAddToQueue: onAddToQueue,
              );
            },
          ),
        ],
        if (results.albums.isNotEmpty) ...[
          SliverToBoxAdapter(child: _SectionTitle(title: l10n.libraryAlbums)),
          SliverList.builder(
            itemCount: results.albums.length,
            itemBuilder: (context, index) {
              final album = results.albums[index];
              return _ResultRow(
                artworkRef: album.artworkRef,
                title: album.title,
                subtitle: [
                  if (album.artist != null) album.artist!,
                  l10n.trackCount(album.trackCount),
                ].join(' · '),
                onTap: () => onOpenAlbum(album),
              );
            },
          ),
        ],
        if (results.artists.isNotEmpty) ...[
          SliverToBoxAdapter(child: _SectionTitle(title: l10n.libraryArtists)),
          SliverList.builder(
            itemCount: results.artists.length,
            itemBuilder: (context, index) {
              final artist = results.artists[index];
              return _ResultRow(
                artworkRef: artist.artworkRef,
                title: artist.name,
                subtitle: l10n.trackCount(artist.trackCount),
                onTap: () => onOpenArtist(artist),
              );
            },
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
      ],
    );
  }
}

/// Uppercase title above one result group.
class _SectionTitle extends StatelessWidget {
  const new({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.sectionHeader.copyWith(
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Row of an album or artist result: cover, title and subtitle.
class _ResultRow extends StatelessWidget {
  const new({
    required this.artworkRef,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final ArtworkRef? artworkRef;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: SizedBox(
          height: AppSizing.trackRow,
          child: Row(
            children: [
              ArtworkImage(artworkRef: artworkRef),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackTitle.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.trackArtist.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(context.icons.forward, size: 18, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty state of the search when nothing matches.
class _NoResults extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(context.icons.search, size: 32, color: AppColors.textMuted),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.noSearchResults,
            style: AppTextStyles.title.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
