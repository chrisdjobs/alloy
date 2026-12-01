import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/domain/track_sort.dart';

/// Matches of one library search, grouped by kind.
final class LibrarySearchResults {
  /// Creates the results.
  const new({
    required this.tracks,
    required this.albums,
    required this.artists,
  });

  /// No match at all.
  static const empty = LibrarySearchResults(
    tracks: [],
    albums: [],
    artists: [],
  );

  /// Tracks whose title, artist or album contains the query.
  final List<Track> tracks;

  /// Albums whose title or artist contains the query.
  final List<Album> albums;

  /// Artists whose name contains the query.
  final List<Artist> artists;

  /// Whether nothing matched the query.
  bool get isEmpty => tracks.isEmpty && albums.isEmpty && artists.isEmpty;
}

/// Searches [library] by track title, artist or album name.
///
/// Matching is case-insensitive and ignores surrounding spaces. Tracks come in
/// the library's default order (title A-Z); albums and artists come sorted by
/// name. An empty query matches nothing.
LibrarySearchResults searchLibrary(List<Track> library, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return LibrarySearchResults.empty;

  bool matches(String? value) =>
      value != null && value.toLowerCase().contains(needle);

  return LibrarySearchResults(
    tracks: sortTracks([
      for (final track in library)
        if (matches(track.title) ||
            matches(track.artist) ||
            matches(track.album))
          track,
    ], TrackSort.titleAscending),
    albums: [
      for (final album in albumsFromTracks(library))
        if (matches(album.title) || matches(album.artist)) album,
    ],
    artists: [
      for (final artist in artistsFromTracks(library))
        if (matches(artist.name)) artist,
    ],
  );
}
