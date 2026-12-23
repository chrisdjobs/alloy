import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/downloader/domain/download_lyrics_lookup.dart';
import 'package:alloy/features/downloader/domain/download_models.dart';
import 'package:alloy/features/library/domain/lyrics_parser.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';

/// Looks up synced lyrics on the library's online lyrics source before a
/// download starts, so the audio file gets the timed LRC embedded.
///
/// The catalog metadata is noisy (featured artists, edition suffixes), so it
/// tries the raw title and artist first and then progressively cleaner
/// variants without album or duration.
final class LrclibDownloadLyrics implements DownloadLyricsLookup {
  /// Creates the lookup over the given lyrics source.
  const new(this._source);

  final LyricsSource _source;

  @override
  Future<Result<String?>> syncedLyrics(DownloadTrack track) async {
    if (track.artist == null && track.albumArtist == null) {
      return const Ok(null);
    }
    Object? lastError;
    StackTrace? lastStackTrace;
    for (final candidate in _variants(track)) {
      final Result<Lyrics?> result;
      try {
        result = await _source.fetch(candidate);
      } on Object catch (error, stackTrace) {
        lastError = error;
        lastStackTrace = stackTrace;
        continue;
      }
      switch (result) {
        case Ok(:final value):
          if (value != null && value.hasSynced) {
            return Ok(encodeLyrics(value));
          }
        case Err(:final failure):
          lastError = failure;
          lastStackTrace = failure.stackTrace;
      }
    }
    if (lastError != null) {
      return Err(
        Failure.io(
          message: 'Could not fetch synced lyrics',
          cause: lastError,
          stackTrace: lastStackTrace,
        ),
      );
    }
    return const Ok(null);
  }

  Iterable<Track> _variants(DownloadTrack track) {
    final rawTitle = track.title.trim();
    final cleanTitle = _cleanTitle(rawTitle);
    final rawArtist = _firstText([track.artist, track.albumArtist]);
    final cleanArtist = rawArtist == null ? null : _cleanArtist(rawArtist);
    final primaryArtist = rawArtist == null ? null : _primaryArtist(rawArtist);
    final album = _firstText([track.album]);
    final albumArtist = _firstText([track.albumArtist]);

    final specs = <_VariantSpec>[
      _VariantSpec(rawTitle, rawArtist, album, track.durationMs),
      _VariantSpec(cleanTitle, cleanArtist, album, track.durationMs),
      _VariantSpec(rawTitle, rawArtist, null, null),
      _VariantSpec(cleanTitle, cleanArtist, null, null),
      if (albumArtist != null && albumArtist != rawArtist)
        _VariantSpec(cleanTitle, albumArtist, album, track.durationMs),
      if (primaryArtist != null && primaryArtist != rawArtist)
        _VariantSpec(cleanTitle, primaryArtist, album, track.durationMs),
      if (primaryArtist != null)
        _VariantSpec(cleanTitle, primaryArtist, null, null),
    ];

    final seen = <String>{};
    final variants = <Track>[];
    for (final spec in specs) {
      final artist = spec.artist;
      if (spec.title.isEmpty || artist == null) continue;
      final key =
          '${spec.title.toLowerCase()}|${artist.toLowerCase()}|'
          '${spec.album?.toLowerCase() ?? ''}|${spec.durationMs ?? ''}';
      if (!seen.add(key)) continue;
      variants.add(
        Track(
          id: 'download:${track.id}',
          sourceId: 'downloader',
          sourceItemId: track.id,
          title: spec.title,
          artist: artist,
          album: spec.album,
          albumArtist: albumArtist,
          durationMs: spec.durationMs,
        ),
      );
    }
    return variants;
  }

  String _cleanTitle(String title) {
    var text = title
        .replaceAll(RegExp(r'\s*[\(\[].*?[\)\]]'), ' ')
        .replaceAll(
          RegExp(
            r'\s*-\s*(?:remaster(?:ed)?(?:\s+\d{4})?|single|album|radio|'
            r'live|explicit|clean|deluxe|bonus|version|edit)\b.*$',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.isEmpty) text = title.trim();
    return text;
  }

  String _cleanArtist(String artist) {
    return artist
        .replaceAll(RegExp(r'\s*[\(\[].*?[\)\]]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _primaryArtist(String artist) {
    final split = _cleanArtist(
      artist,
    ).split(RegExp(r'\s*(?:;|,|&|\sfeat\.?\s|\sft\.?\s|\swith\s|\sand\s)\s*'));
    for (final part in split) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return artist.trim();
  }

  String? _firstText(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }
}

final class _VariantSpec {
  const new(this.title, this.artist, this.album, this.durationMs);

  final String title;
  final String? artist;
  final String? album;
  final int? durationMs;
}
