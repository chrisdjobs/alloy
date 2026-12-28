import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/track.dart';

/// An album assembled from the tracks the library already holds.
///
/// Pure Dart: the presentation only groups what the source reported, so no
/// album metadata is invented.
final class Album {
  /// Creates an album.
  const new({
    required this.id,
    required this.title,
    required this.artist,
    required this.trackCount,
    this.artworkRef,
  });

  /// Stable key of the album: normalized album artist and title.
  final String id;

  /// Album title as the first track of the group spelled it.
  final String title;

  /// Album artist of the group, falling back to its track artist.
  final String? artist;

  /// Number of tracks of the album.
  final int trackCount;

  /// First cover found among the tracks.
  final ArtworkRef? artworkRef;
}

/// Normalized key that groups tracks of the same album.
///
/// An album is identified by its album artist and title. Tracks with different
/// song artists still share the album when they agree on the album artist;
/// without an album artist the track artist stands in for it.
String albumKey({required String title, String? albumArtist, String? artist}) {
  final credit = _nonEmpty(albumArtist) ?? _nonEmpty(artist);
  return '${artistKey(credit ?? '')}\u0000${title.trim().toLowerCase()}';
}

/// Groups [tracks] by album title and artist.
///
/// Tracks without an album name are skipped: they belong to no album row.
/// Groups are sorted case-insensitively by title.
List<Album> albumsFromTracks(List<Track> tracks) {
  final grouped = <String, List<Track>>{};
  for (final track in tracks) {
    final title = track.album?.trim();
    if (title == null || title.isEmpty) continue;
    final key = albumKey(
      albumArtist: track.albumArtist,
      artist: track.artist,
      title: title,
    );
    (grouped[key] ??= []).add(track);
  }

  final albums =
      [
        for (final entry in grouped.entries)
          Album(
            id: entry.key,
            title: entry.value.first.album!.trim(),
            artist: _albumArtist(entry.value.first),
            trackCount: entry.value.length,
            artworkRef: _firstArtwork(entry.value),
          ),
      ]..sort(
        (left, right) =>
            left.title.toLowerCase().compareTo(right.title.toLowerCase()),
      );
  return albums;
}

/// Tracks of [tracks] that belong to [album].
List<Track> albumTracks(List<Track> tracks, Album album) {
  return [
    for (final track in tracks)
      if (track.album != null &&
          albumKey(
                albumArtist: track.albumArtist,
                artist: track.artist,
                title: track.album!,
              ) ==
              album.id)
        track,
  ];
}

String? _albumArtist(Track track) =>
    _nonEmpty(track.albumArtist) ?? _nonEmpty(track.artist);

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

ArtworkRef? _firstArtwork(List<Track> tracks) {
  for (final track in tracks) {
    final artwork = track.artworkRef;
    if (artwork != null) return artwork;
  }
  return null;
}
