/// A downloadable FLAC track resolved from an online catalog.
final class DownloadTrack {
  /// Creates a downloadable track.
  const new({
    required this.id,
    required this.title,
    required this.audioUrl,
    this.artist,
    this.album,
    this.albumArtist,
    this.genre,
    this.year,
    this.trackNumber,
    this.trackTotal,
    this.durationMs,
    this.sizeBytes,
    this.coverUrl,
  });

  /// Stable id of the track inside the catalog.
  final String id;

  /// Track title.
  final String title;

  /// Direct URL of the FLAC file.
  final String audioUrl;

  /// Performer shown as the track artist.
  final String? artist;

  /// Album the track belongs to.
  final String? album;

  /// Performer credited for the album.
  final String? albumArtist;

  /// Musical genre, when the catalog reports one.
  final String? genre;

  /// Release year.
  final int? year;

  /// Position of the track inside its album.
  final int? trackNumber;

  /// Number of tracks in the album.
  final int? trackTotal;

  /// Track length in milliseconds.
  final int? durationMs;

  /// Size of the FLAC file in bytes, when known.
  final int? sizeBytes;

  /// URL of the cover art, when the catalog has one.
  final String? coverUrl;

  /// Tags written into the downloaded FLAC, keyed by tag name.
  Map<String, String> toTags() {
    return {
      'TITLE': ?_text(title),
      'ARTIST': ?_text(artist),
      'ALBUM': ?_text(album),
      'ALBUMARTIST': ?_text(albumArtist),
      'GENRE': ?_text(genre),
      'DATE': ?year?.toString(),
      'TRACKNUMBER': ?trackNumber?.toString(),
      'TRACKTOTAL': ?trackTotal?.toString(),
    };
  }

  String? _text(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

/// A downloadable album with its track list.
final class DownloadAlbum {
  /// Creates a downloadable album.
  const new({
    required this.id,
    required this.title,
    required this.tracks,
    this.artist,
    this.year,
    this.coverUrl,
    this.genre,
  });

  /// Stable id of the album inside the catalog.
  final String id;

  /// Album title.
  final String title;

  /// Tracks in playback order.
  final List<DownloadTrack> tracks;

  /// Album artist.
  final String? artist;

  /// Release year.
  final int? year;

  /// URL of the cover art, when the catalog has one.
  final String? coverUrl;

  /// Musical genre, when the catalog reports one.
  final String? genre;

  /// Number of downloadable tracks in the album.
  int get trackCount => tracks.length;
}

/// Matches returned by a catalog search, grouped by kind.
final class DownloadSearchResults {
  /// Creates search results.
  const new({this.albums = const [], this.tracks = const []});

  /// Album matches, best first.
  final List<DownloadAlbum> albums;

  /// Individual track matches, best first.
  final List<DownloadTrack> tracks;

  /// Whether nothing matched the query.
  bool get isEmpty => albums.isEmpty && tracks.isEmpty;
}
