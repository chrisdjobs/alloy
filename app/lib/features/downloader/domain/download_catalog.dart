import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';

/// A catalog album (and optionally track) that a free-text query refers to.
final class CatalogSuggestion {
  /// Creates a suggestion.
  const new({required this.artist, required this.album, this.trackTitle});

  /// Performing artist of the album.
  final String artist;

  /// Album title.
  final String album;

  /// Track the query refers to, when the query named a track.
  final String? trackTitle;
}

/// Searches a catalog of downloadable music (Free Music Archive, Jamendo,
/// Audius, Musopen, Internet Archive and YouTube Music) for native 320 kbps
/// MP3, lossless tracks or the native M4A stream of YouTube Music.
abstract interface class DownloadCatalog {
  /// Finds albums and individual tracks matching [query].
  Future<Result<DownloadSearchResults>> search(String query);
}

/// Resolves a free-text query to albums and tracks in a metadata catalog.
///
/// Used as a fallback when searching the audio catalog directly finds nothing
/// usable, such as a bare track name whose album item has a different title.
abstract interface class CatalogSuggestionSource {
  /// Returns candidate albums and tracks for [query], best first.
  Future<Result<List<CatalogSuggestion>>> suggest(String query);
}
