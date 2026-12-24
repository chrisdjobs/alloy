import 'package:alloy/features/playlists/domain/playlist.dart';

/// Order of the playlists tab.
enum PlaylistSort {
  /// Name, A to Z.
  titleAscending,

  /// Name, Z to A.
  titleDescending,

  /// Newest list first.
  recentlyAdded,
}

/// Returns [playlists] ordered by [sort].
///
/// The favorites list stays pinned first; the custom lists follow in [sort]
/// order, with ties broken by name and missing creation dates last.
List<Playlist> sortPlaylists(List<Playlist> playlists, PlaylistSort sort) {
  final favorites = [
    for (final playlist in playlists)
      if (playlist.kind == PlaylistKind.favorites) playlist,
  ];
  final custom = [
    for (final playlist in playlists)
      if (playlist.kind != PlaylistKind.favorites) playlist,
  ];
  switch (sort) {
    case PlaylistSort.titleAscending:
      custom.sort(_byName);
    case PlaylistSort.titleDescending:
      custom.sort((a, b) => _compareText(b.name, a.name));
    case PlaylistSort.recentlyAdded:
      custom.sort((a, b) {
        final byDate = _compareOptional(
          a.createdAt,
          b.createdAt,
          descending: true,
        );
        return byDate != 0 ? byDate : _byName(a, b);
      });
  }
  return [...favorites, ...custom];
}

int _byName(Playlist a, Playlist b) {
  final byName = _compareText(a.name, b.name);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

int _compareText(String a, String b) =>
    a.toLowerCase().compareTo(b.toLowerCase());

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
