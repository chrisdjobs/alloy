import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
import 'package:alloy/features/library/domain/track.dart';

/// Order of the artists tab.
enum ArtistSort {
  /// Name, A to Z.
  titleAscending,

  /// Name, Z to A.
  titleDescending,

  /// Artists with the most tracks first.
  mostTracks,

  /// Artists with the most albums first.
  mostAlbums,

  /// Artists with the most counted plays first.
  mostPlayed,
}

/// Returns [artists] ordered by [sort].
///
/// The input list is left untouched. [tracks] supplies the album count and
/// play count behind each artist; [playCounts] maps track ids to their counted
/// plays. Ties fall back to the name.
List<Artist> sortArtists(
  List<Artist> artists,
  ArtistSort sort, {
  List<Track> tracks = const [],
  Map<String, int> playCounts = const {},
  ArtistGroupBy groupBy = ArtistGroupBy.songArtist,
  bool splitCollaborations = false,
}) {
  final stats = _artistStats(
    tracks,
    playCounts,
    groupBy: groupBy,
    splitCollaborations: splitCollaborations,
  );
  final ordered = [...artists];
  switch (sort) {
    case ArtistSort.titleAscending:
      ordered.sort(_byName);
    case ArtistSort.titleDescending:
      ordered.sort((a, b) {
        final byName = _compareText(b.name, a.name);
        return byName != 0 ? byName : a.id.compareTo(b.id);
      });
    case ArtistSort.mostTracks:
      ordered.sort(
        (a, b) => _thenByName(
          _compareOptional(a.trackCount, b.trackCount, descending: true),
          a,
          b,
        ),
      );
    case ArtistSort.mostAlbums:
      ordered.sort(
        (a, b) => _thenByName(
          _compareOptional(
            stats[a.id]?.albumCount,
            stats[b.id]?.albumCount,
            descending: true,
          ),
          a,
          b,
        ),
      );
    case ArtistSort.mostPlayed:
      ordered.sort(
        (a, b) => _thenByName(
          _compareOptional(
            stats[a.id]?.playCount,
            stats[b.id]?.playCount,
            descending: true,
          ),
          a,
          b,
        ),
      );
  }
  return ordered;
}

class _ArtistStats {
  const new({this.albumCount, this.playCount});

  final int? albumCount;
  final int? playCount;
}

Map<String, _ArtistStats> _artistStats(
  List<Track> tracks,
  Map<String, int> playCounts, {
  required ArtistGroupBy groupBy,
  required bool splitCollaborations,
}) {
  final albums = <String, Set<String>>{};
  final plays = <String, int>{};
  for (final track in tracks) {
    final credits = trackArtistCredits(
      track,
      groupBy: groupBy,
      splitCollaborations: splitCollaborations,
    );
    final ids = credits.isEmpty
        ? const [unknownArtistId]
        : [for (final name in credits) artistKey(name)];
    final album = track.album?.trim();
    final albumTitle = album == null || album.isEmpty ? null : album;
    final count = playCounts[track.id] ?? 0;
    for (final id in ids) {
      if (albumTitle != null) {
        (albums[id] ??= <String>{}).add(
          albumKey(
            albumArtist: track.albumArtist,
            artist: track.artist,
            title: albumTitle,
          ),
        );
      }
      if (count > 0) plays[id] = (plays[id] ?? 0) + count;
    }
  }
  return {
    for (final id in {...albums.keys, ...plays.keys})
      id: _ArtistStats(
        albumCount: albums[id]?.length ?? 0,
        playCount: plays[id] ?? 0,
      ),
  };
}

int _byName(Artist a, Artist b) {
  final byName = _compareText(a.name, b.name);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

int _thenByName(int comparison, Artist a, Artist b) =>
    comparison != 0 ? comparison : _byName(a, b);

/// Case-insensitive text order; missing values go last.
int _compareText(String? a, String? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return a.toLowerCase().compareTo(b.toLowerCase());
}

/// Value order; missing values go last no matter the direction.
int _compareOptional<T extends Comparable<T>>(
  T? a,
  T? b, {
  bool descending = false,
}) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  final compared = a.compareTo(b);
  return descending ? -compared : compared;
}
