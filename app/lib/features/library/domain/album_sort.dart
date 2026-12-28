import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/track.dart';

/// Order of the albums tab.
enum AlbumSort {
  /// Title, A to Z.
  titleAscending,

  /// Title, Z to A.
  titleDescending,

  /// Newest release year first.
  yearNewest,

  /// Oldest release year first.
  yearOldest,

  /// Most recently added album first.
  recentlyAdded,

  /// Album artist, A to Z.
  artist,

  /// Albums with the most tracks first.
  mostTracks,

  /// Albums with the most counted plays first.
  mostPlayed,
}

/// Returns [albums] ordered by [sort].
///
/// The input list is left untouched. [tracks] supplies the release year, date
/// added and play counts behind each album; [playCounts] maps track ids to
/// their counted plays. Ties fall back to the title and albums missing the
/// sort value go last.
List<Album> sortAlbums(
  List<Album> albums,
  AlbumSort sort, {
  List<Track> tracks = const [],
  Map<String, int> playCounts = const {},
}) {
  final stats = _albumStats(tracks, playCounts);
  final ordered = [...albums];
  switch (sort) {
    case AlbumSort.titleAscending:
      ordered.sort(_byTitle);
    case AlbumSort.titleDescending:
      ordered.sort((a, b) {
        final byTitle = _compareText(b.title, a.title);
        return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
      });
    case AlbumSort.yearNewest:
      ordered.sort(
        (a, b) => _thenByTitle(
          _compareOptional(
            stats[a.id]?.year,
            stats[b.id]?.year,
            descending: true,
          ),
          a,
          b,
        ),
      );
    case AlbumSort.yearOldest:
      ordered.sort(
        (a, b) => _thenByTitle(
          _compareOptional(stats[a.id]?.year, stats[b.id]?.year),
          a,
          b,
        ),
      );
    case AlbumSort.recentlyAdded:
      ordered.sort(
        (a, b) => _thenByTitle(
          _compareOptional(
            stats[a.id]?.dateAdded,
            stats[b.id]?.dateAdded,
            descending: true,
          ),
          a,
          b,
        ),
      );
    case AlbumSort.artist:
      ordered.sort(_byArtist);
    case AlbumSort.mostTracks:
      ordered.sort(
        (a, b) => _thenByTitle(
          _compareOptional(a.trackCount, b.trackCount, descending: true),
          a,
          b,
        ),
      );
    case AlbumSort.mostPlayed:
      ordered.sort(
        (a, b) => _thenByTitle(
          _compareOptional(
            stats[a.id]?.playCount ?? 0,
            stats[b.id]?.playCount ?? 0,
            descending: true,
          ),
          a,
          b,
        ),
      );
  }
  return ordered;
}

class _AlbumStats {
  const new({this.year, this.dateAdded, this.playCount = 0});

  final int? year;
  final DateTime? dateAdded;
  final int playCount;
}

Map<String, _AlbumStats> _albumStats(
  List<Track> tracks,
  Map<String, int> playCounts,
) {
  final years = <String, int>{};
  final added = <String, DateTime>{};
  final plays = <String, int>{};
  for (final track in tracks) {
    final title = track.album?.trim();
    if (title == null || title.isEmpty) continue;
    final id = albumKey(
      albumArtist: track.albumArtist,
      artist: track.artist,
      title: title,
    );
    final year = track.year;
    if (year != null) {
      years.update(
        id,
        (current) => year > current ? year : current,
        ifAbsent: () => year,
      );
    }
    final date = track.dateAdded;
    if (date != null) {
      added.update(
        id,
        (current) => date.isAfter(current) ? date : current,
        ifAbsent: () => date,
      );
    }
    final count = playCounts[track.id] ?? 0;
    if (count > 0) plays[id] = (plays[id] ?? 0) + count;
  }
  return {
    for (final id in {...years.keys, ...added.keys, ...plays.keys})
      id: _AlbumStats(
        year: years[id],
        dateAdded: added[id],
        playCount: plays[id] ?? 0,
      ),
  };
}

int _byTitle(Album a, Album b) {
  final byTitle = _compareText(a.title, b.title);
  return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
}

int _byArtist(Album a, Album b) {
  final byArtist = _compareText(a.artist, b.artist);
  return _thenByTitle(byArtist, a, b);
}

int _thenByTitle(int comparison, Album a, Album b) =>
    comparison != 0 ? comparison : _byTitle(a, b);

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
