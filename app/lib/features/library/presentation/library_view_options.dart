import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'library_view_options.g.dart';

/// Order and row options of each library tab.
class LibraryViewOptions {
  /// Creates options; the defaults match the list order the library opens
  /// with.
  const new({
    this.tracksSort = TrackSort.titleAscending,
    this.showDuration = false,
    this.playlistsSort = PlaylistSort.titleAscending,
    this.artistsSort = ArtistSort.titleAscending,
    this.albumsSort = AlbumSort.titleAscending,
  });

  /// Order of the tracks section.
  final TrackSort tracksSort;

  /// Whether every track row shows the track length.
  final bool showDuration;

  /// Order of the playlists section.
  final PlaylistSort playlistsSort;

  /// Order of the artists section.
  final ArtistSort artistsSort;

  /// Order of the albums section.
  final AlbumSort albumsSort;

  /// Returns a copy with the given fields replaced.
  LibraryViewOptions copyWith({
    TrackSort? tracksSort,
    bool? showDuration,
    PlaylistSort? playlistsSort,
    ArtistSort? artistsSort,
    AlbumSort? albumsSort,
  }) {
    return LibraryViewOptions(
      tracksSort: tracksSort ?? this.tracksSort,
      showDuration: showDuration ?? this.showDuration,
      playlistsSort: playlistsSort ?? this.playlistsSort,
      artistsSort: artistsSort ?? this.artistsSort,
      albumsSort: albumsSort ?? this.albumsSort,
    );
  }
}

/// Holds the chosen options of every library tab while the app is running.
@Riverpod(keepAlive: true)
class LibraryViewOptionsNotifier extends _$LibraryViewOptionsNotifier {
  @override
  LibraryViewOptions build() => const LibraryViewOptions();

  /// Replaces every tab option at once, used when stored settings load or
  /// change.
  void replace(LibraryViewOptions value) {
    if (state.tracksSort == value.tracksSort &&
        state.showDuration == value.showDuration &&
        state.playlistsSort == value.playlistsSort &&
        state.artistsSort == value.artistsSort &&
        state.albumsSort == value.albumsSort) {
      return;
    }
    state = value;
  }

  /// Reorders the tracks section.
  void setTracksSort(TrackSort sort) =>
      state = state.copyWith(tracksSort: sort);

  /// Shows or hides the track length in every tracks row.
  void setShowDuration(bool show) => state = state.copyWith(showDuration: show);

  /// Reorders the playlists section.
  void setPlaylistsSort(PlaylistSort sort) =>
      state = state.copyWith(playlistsSort: sort);

  /// Reorders the artists section.
  void setArtistsSort(ArtistSort sort) =>
      state = state.copyWith(artistsSort: sort);

  /// Reorders the albums section.
  void setAlbumsSort(AlbumSort sort) =>
      state = state.copyWith(albumsSort: sort);
}
