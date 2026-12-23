/// Audio container of a downloadable track.
///
/// Declared from most to least preferred: MP3 at 320 kbps wins when a catalog
/// offers it, then lossless, then the remaining lossy formats. MP3 below
/// 320 kbps is not an accepted download format.
enum DownloadAudioFormat {
  /// MPEG-1/2 Layer III at 320 kbps.
  mp3_320(extension: 'mp3', label: 'MP3 320', mimeType: 'audio/mpeg'),

  /// Native FLAC stream.
  flac(extension: 'flac', label: 'FLAC', mimeType: 'audio/flac'),

  /// MPEG-4 audio (ALAC or AAC) in an `.m4a` container.
  m4a(extension: 'm4a', label: 'M4A', mimeType: 'audio/mp4'),

  /// Ogg Vorbis.
  ogg(extension: 'ogg', label: 'OGG', mimeType: 'audio/ogg'),

  /// Ogg Opus.
  opus(extension: 'opus', label: 'OPUS', mimeType: 'audio/ogg');

  new({required this.extension, required this.label, required this.mimeType});

  /// File extension without the dot.
  final String extension;

  /// Short uppercase label shown in the UI.
  final String label;

  /// MIME type used when publishing the finished file.
  final String mimeType;
}

/// A downloadable audio track resolved from an online catalog.
final class DownloadTrack {
  /// Creates a downloadable track.
  const new({
    required this.id,
    required this.title,
    required this.audioUrl,
    required this.format,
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

  /// Direct URL of the audio file.
  final String audioUrl;

  /// Container of the audio file behind [audioUrl].
  final DownloadAudioFormat format;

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

  /// Size of the audio file in bytes, when known.
  final int? sizeBytes;

  /// URL of the cover art, when the catalog has one.
  final String? coverUrl;

  /// Tags written into the downloaded file, keyed by tag name.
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

  /// Best format among the tracks (MP3 320 first, then the rest in order).
  DownloadAudioFormat? get bestFormat {
    DownloadAudioFormat? best;
    for (final track in tracks) {
      if (best == null || track.format.index < best.index) {
        best = track.format;
      }
    }
    return best;
  }

  /// Sum of the known track sizes in bytes; null when none reports a size.
  int? get totalSizeBytes {
    int? total;
    for (final track in tracks) {
      final size = track.sizeBytes;
      if (size == null) continue;
      total = (total ?? 0) + size;
    }
    return total;
  }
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
