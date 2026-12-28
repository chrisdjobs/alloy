import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
import 'package:alloy/features/library/domain/track.dart';

/// Name of the artist row that gathers tracks without an artist credit.
const String unknownArtistName = '<unknown>';

/// Stable id of [unknownArtistName].
const String unknownArtistId = '<unknown>';

/// Splits collaboration credits: commas, semicolons, symbols and joining
/// words such as "feat." or "with".
final _collaborationSeparator = RegExp(
  r'\s*(?:,|;|&|\+)\s*|\s+(?:feat\.?|ft\.?|featuring|with|vs\.?|x)\s+',
  caseSensitive: false,
);

/// An artist assembled from the tracks the library already holds.
///
/// Pure Dart: the presentation only groups what the source reported, so no
/// artist metadata is invented.
final class Artist {
  /// Creates an artist.
  const new({
    required this.id,
    required this.name,
    required this.trackCount,
    this.albumCount = 0,
    this.artworkRef,
  });

  /// Stable key of the artist: the normalized name.
  final String id;

  /// Name as the first track of the group spelled it.
  final String name;

  /// Number of tracks credited to the artist.
  final int trackCount;

  /// Number of distinct albums among the artist's tracks.
  final int albumCount;

  /// First cover found among the tracks.
  final ArtworkRef? artworkRef;
}

/// Normalized key that groups tracks of the same artist.
String artistKey(String name) => name.trim().toLowerCase();

/// Names [track] is credited to under [groupBy].
///
/// [groupBy] picks the song or album artist tag; [splitCollaborations] splits
/// a collaboration such as "A & B" into each credited name. Names are trimmed
/// and repeated credits within a track are dropped. Tracks without a usable
/// credit return an empty list.
List<String> trackArtistCredits(
  Track track, {
  ArtistGroupBy groupBy = ArtistGroupBy.songArtist,
  bool splitCollaborations = false,
}) {
  final songArtist = _nonEmpty(track.artist);
  final raw = switch (groupBy) {
    ArtistGroupBy.songArtist => songArtist,
    ArtistGroupBy.albumArtist => _nonEmpty(track.albumArtist) ?? songArtist,
  };
  if (raw == null) return const [];
  if (!splitCollaborations) return [raw];

  final credits = <String>[];
  final keys = <String>{};
  for (final part in raw.split(_collaborationSeparator)) {
    final name = part.trim();
    if (name.isEmpty || !keys.add(artistKey(name))) continue;
    credits.add(name);
  }
  return credits;
}

/// Groups [tracks] by artist name.
///
/// Tracks without an artist credit are skipped unless [includeUnknown] is on;
/// they then gather in the [unknownArtistName] row. [groupBy] picks the song or
/// album artist tag and [splitCollaborations] credits a track to every name of
/// a collaboration. Groups are sorted case-insensitively by name.
List<Artist> artistsFromTracks(
  List<Track> tracks, {
  ArtistGroupBy groupBy = ArtistGroupBy.songArtist,
  bool includeUnknown = false,
  bool splitCollaborations = false,
}) {
  final grouped = <String, List<Track>>{};
  final names = <String, String>{};
  for (final track in tracks) {
    final credits = trackArtistCredits(
      track,
      groupBy: groupBy,
      splitCollaborations: splitCollaborations,
    );
    if (credits.isEmpty) {
      if (!includeUnknown) continue;
      (grouped[unknownArtistId] ??= []).add(track);
      names[unknownArtistId] = unknownArtistName;
      continue;
    }
    for (final name in credits) {
      final id = artistKey(name);
      (grouped[id] ??= []).add(track);
      names.putIfAbsent(id, () => name);
    }
  }

  final artists =
      [
        for (final entry in grouped.entries)
          Artist(
            id: entry.key,
            name: names[entry.key] ?? entry.key,
            trackCount: entry.value.length,
            albumCount: _albumCount(entry.value),
            artworkRef: _firstArtwork(entry.value),
          ),
      ]..sort(
        (left, right) =>
            left.name.toLowerCase().compareTo(right.name.toLowerCase()),
      );
  return artists;
}

/// Tracks of [tracks] credited to [artist].
List<Track> artistTracks(
  List<Track> tracks,
  Artist artist, {
  ArtistGroupBy groupBy = ArtistGroupBy.songArtist,
  bool splitCollaborations = false,
}) {
  return [
    for (final track in tracks)
      if (_matchesArtist(track, artist, groupBy, splitCollaborations)) track,
  ];
}

bool _matchesArtist(
  Track track,
  Artist artist,
  ArtistGroupBy groupBy,
  bool splitCollaborations,
) {
  final credits = trackArtistCredits(
    track,
    groupBy: groupBy,
    splitCollaborations: splitCollaborations,
  );
  if (credits.isEmpty) return artist.id == unknownArtistId;
  for (final name in credits) {
    if (artistKey(name) == artist.id) return true;
  }
  return false;
}

int _albumCount(List<Track> tracks) {
  final albums = <String>{};
  for (final track in tracks) {
    final title = _nonEmpty(track.album);
    if (title != null) {
      albums.add(
        albumKey(
          albumArtist: track.albumArtist,
          artist: track.artist,
          title: title,
        ),
      );
    }
  }
  return albums.length;
}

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
