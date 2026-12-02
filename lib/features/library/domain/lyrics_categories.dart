import 'package:alloy/features/library/domain/track.dart';

/// Filter of the Lyrics screen: which kind of lyrics to list.
enum LyricsFilter {
  /// Tracks with time-synced lyrics.
  synced,

  /// Tracks with plain-text lyrics.
  textOnly,

  /// Tracks without lyrics.
  none,
}

/// Library tracks grouped by the lyrics stored in their tags.
final class LyricsLibrary {
  /// Creates the groups.
  const new({required this.synced, required this.textOnly, required this.none});

  /// Tracks with time-synced lyrics.
  final List<Track> synced;

  /// Tracks with plain-text lyrics.
  final List<Track> textOnly;

  /// Tracks without lyrics.
  final List<Track> none;

  /// Tracks of [filter], in library order.
  List<Track> tracksFor(LyricsFilter filter) => switch (filter) {
    LyricsFilter.synced => synced,
    LyricsFilter.textOnly => textOnly,
    LyricsFilter.none => none,
  };

  /// Number of tracks of [filter].
  int count(LyricsFilter filter) => tracksFor(filter).length;
}

/// LRC timestamp such as `[00:12.34]`, the same pattern the player detects.
final _syncedLyrics = RegExp(r'\[\d{2}:\d{2}\.\d{2,3}\]');

/// Splits [tracks] by the lyrics stored during the scan.
///
/// Mirrors `lyricsBreakdown` of the Home statistics, so both surfaces always
/// report the same counts.
LyricsLibrary lyricsLibrary(List<Track> tracks) {
  final synced = <Track>[];
  final textOnly = <Track>[];
  final none = <Track>[];
  for (final track in tracks) {
    final lyrics = track.lyrics;
    if (lyrics == null || lyrics.trim().isEmpty) {
      none.add(track);
    } else if (_syncedLyrics.hasMatch(lyrics)) {
      synced.add(track);
    } else {
      textOnly.add(track);
    }
  }
  return LyricsLibrary(synced: synced, textOnly: textOnly, none: none);
}
