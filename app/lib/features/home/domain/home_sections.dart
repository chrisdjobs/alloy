import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/features/library/domain/track.dart';

/// An album assembled from the tracks the library already holds.
///
/// Pure Dart: the Home presentation only groups what the source reported, so
/// no album metadata is invented.
final class HomeAlbum {
  /// Creates an album.
  const new({
    required this.title,
    required this.artist,
    required this.tracks,
    required this.artworkRef,
  });

  /// Album title.
  final String title;

  /// Artist shared by the album's tracks, when known.
  final String? artist;

  /// Tracks of the album, in library order.
  final List<Track> tracks;

  /// First cover found among the tracks.
  final ArtworkRef? artworkRef;
}

/// Window used by the Home statistics sections.
enum HomePeriod {
  /// Last seven days.
  week,

  /// Last thirty days.
  month,
}

/// Kinds of generated mixes; the presentation resolves their titles.
enum HomeMixKind {
  /// What the listener plays the most right now.
  onRotation,

  /// Tracks that deserve another listen.
  deepCuts,
}

/// A generated selection of tracks shown in the "Mixes for you" carousel.
final class HomeMix {
  /// Creates a mix.
  const new({required this.kind, required this.tracks, required this.artworks});

  /// Which mix this is; drives its localized title and subtitle.
  final HomeMixKind kind;

  /// Tracks of the mix, in playback order.
  final List<Track> tracks;

  /// Up to four distinct covers of the mix, for its collage.
  final List<ArtworkRef> artworks;
}

/// One row of the "Most played" ranking.
final class MostPlayedEntry {
  /// Creates an entry.
  const new({required this.track, required this.playCount});

  /// Ranked track.
  final Track track;

  /// Number of plays inside the selected period.
  final int playCount;
}

/// One bar of the Home activity chart.
final class ActivityPoint {
  /// Creates a bar.
  const new({required this.date, required this.plays});

  /// Day the bar belongs to.
  final DateTime date;

  /// Number of plays of that day.
  final int plays;
}

/// Headline figures of the Home activity card.
final class ActivitySummary {
  /// Creates the summary.
  const new({
    required this.today,
    required this.thisWeek,
    required this.streakDays,
  });

  /// Listening time of today.
  final Duration today;

  /// Listening time of the last seven days.
  final Duration thisWeek;

  /// Consecutive days with at least one play, counting back from today.
  final int streakDays;
}

/// Library totals shown by the Home statistics card.
final class HomeStatistics {
  /// Creates the totals.
  const new({
    required this.trackCount,
    required this.albumCount,
    required this.artistCount,
    required this.totalDuration,
  });

  /// Number of tracks in the library.
  final int trackCount;

  /// Number of distinct album names.
  final int albumCount;

  /// Number of distinct artist names.
  final int artistCount;

  /// Total listening length of the library.
  final Duration totalDuration;
}

/// Lyrics availability of the library, shown by the statistics card.
final class LyricsBreakdown {
  /// Creates the breakdown.
  const new({required this.synced, required this.textOnly, required this.none});

  /// Tracks with time-synced lyrics.
  final int synced;

  /// Tracks with plain-text lyrics.
  final int textOnly;

  /// Tracks without lyrics.
  final int none;

  /// Tracks counted in the breakdown.
  int get total => synced + textOnly + none;
}

/// Plays read from the library for the selected Home period.
final class HomePlayHistory {
  /// Creates the snapshot.
  const new({required this.counts, required this.daily});

  /// Empty history, used until the first query lands.
  static const empty = HomePlayHistory(
    counts: <String, int>{},
    daily: <DateTime, int>{},
  );

  /// Plays of every track, keyed by track id.
  final Map<String, int> counts;

  /// Plays per local day, keyed by midnight of the day.
  final Map<DateTime, int> daily;
}

/// LRC timestamp such as `[00:12.34]`, the same pattern the player detects.
final _syncedLyrics = RegExp(r'\[\d{2}:\d{2}\.\d{2,3}\]');

/// Mixes built from the real play history of the selected period.
///
/// "On rotation" only lists tracks with plays and "Deep cuts" only tracks
/// without any. A mix without tracks is left out, so a quiet week never shows
/// a selection that pretends to be listened to.
List<HomeMix> mixesForYou(
  List<Track> tracks,
  Map<String, int> playCounts, {
  int limit = 10,
}) {
  if (tracks.isEmpty) return const [];

  HomeMix? build(HomeMixKind kind, Iterable<Track> source) {
    final selection = source.take(limit).toList(growable: false);
    if (selection.isEmpty) return null;
    return HomeMix(
      kind: kind,
      tracks: selection,
      artworks: _collageArtworks(selection),
    );
  }

  final indexed = tracks.indexed.toList(growable: false);
  final played =
      [
        for (final entry in indexed)
          if ((playCounts[entry.$2.id] ?? 0) > 0) entry,
      ]..sort(
        (left, right) =>
            _byPlayCount(left, right, playCounts, descending: true),
      );
  final unplayed = [
    for (final (_, track) in indexed)
      if ((playCounts[track.id] ?? 0) == 0) track,
  ];

  final onRotation = build(HomeMixKind.onRotation, [
    for (final (_, track) in played) track,
  ]);
  final deepCuts = build(HomeMixKind.deepCuts, unplayed);

  return [?onRotation, ?deepCuts];
}

/// Ranks the tracks with at least one play inside the selected period.
///
/// Tracks without plays are left out instead of showing a fake zero row.
List<MostPlayedEntry> mostPlayed(
  List<Track> tracks,
  Map<String, int> playCounts, {
  int limit = 5,
}) {
  final ranked = <MostPlayedEntry>[
    for (final track in tracks)
      if ((playCounts[track.id] ?? 0) > 0)
        MostPlayedEntry(track: track, playCount: playCounts[track.id]!),
  ]..sort((left, right) => right.playCount.compareTo(left.playCount));
  return ranked.take(limit).toList(growable: false);
}

/// One bar per day of [period], filled with the real plays of that day.
List<ActivityPoint> activityPoints(
  HomePeriod period,
  Map<DateTime, int> playsByDay, {
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final days = period == HomePeriod.week ? 7 : 30;
  return [
    for (var offset = days - 1; offset >= 0; offset--)
      _activityPoint(today, offset, playsByDay),
  ];
}

ActivityPoint _activityPoint(
  DateTime today,
  int offset,
  Map<DateTime, int> playsByDay,
) {
  final date = DateTime(today.year, today.month, today.day - offset);
  return ActivityPoint(date: date, plays: playsByDay[date] ?? 0);
}

/// Library totals: real counts and length, no play history needed.
HomeStatistics homeStatistics(List<Track> tracks) {
  final albums = <String>{};
  final artists = <String>{};
  var duration = Duration.zero;
  for (final track in tracks) {
    final album = track.album?.trim();
    if (album != null && album.isNotEmpty) albums.add(album);
    final artist = track.artist?.trim();
    if (artist != null && artist.isNotEmpty) artists.add(artist);
    final length = track.duration;
    if (length != null) duration += length;
  }
  return HomeStatistics(
    trackCount: tracks.length,
    albumCount: albums.length,
    artistCount: artists.length,
    totalDuration: duration,
  );
}

/// Average length of the tracks that reported one.
///
/// The activity summary estimates listening time with it; a library without
/// lengths falls back to zero instead of inventing a duration.
Duration averageTrackLength(List<Track> tracks) {
  var total = Duration.zero;
  var counted = 0;
  for (final track in tracks) {
    final length = track.duration;
    if (length == null) continue;
    total += length;
    counted++;
  }
  return counted == 0 ? Duration.zero : total ~/ counted;
}

/// Lyrics availability read from the lyrics stored during the scan.
LyricsBreakdown lyricsBreakdown(List<Track> tracks) {
  var synced = 0;
  var textOnly = 0;
  for (final track in tracks) {
    final lyrics = track.lyrics;
    if (lyrics == null || lyrics.trim().isEmpty) continue;
    if (_syncedLyrics.hasMatch(lyrics)) {
      synced++;
    } else {
      textOnly++;
    }
  }
  return LyricsBreakdown(
    synced: synced,
    textOnly: textOnly,
    none: tracks.length - synced - textOnly,
  );
}

/// Headline figures of [points], with time estimated from [averageTrack].
ActivitySummary activitySummary(
  List<ActivityPoint> points,
  Duration averageTrack,
) {
  if (points.isEmpty) {
    return const ActivitySummary(
      today: Duration.zero,
      thisWeek: Duration.zero,
      streakDays: 0,
    );
  }
  final weekPoints = points.length <= 7
      ? points
      : points.sublist(points.length - 7);
  var streak = 0;
  for (var i = points.length - 1; i >= 0 && points[i].plays > 0; i--) {
    streak++;
  }
  return ActivitySummary(
    today: averageTrack * points.last.plays,
    thisWeek:
        averageTrack * weekPoints.fold(0, (sum, point) => sum + point.plays),
    streakDays: streak,
  );
}

/// Newest tracks first, capped at [limit].
///
/// Tracks without a date keep their library order at the end instead of
/// jumping to the front.
List<Track> recentlyAddedTracks(List<Track> tracks, {int limit = 12}) {
  final sorted = [...tracks]
    ..sort((left, right) {
      final leftDate = left.dateAdded;
      final rightDate = right.dateAdded;
      if (leftDate == null && rightDate == null) return 0;
      if (leftDate == null) return 1;
      if (rightDate == null) return -1;
      return rightDate.compareTo(leftDate);
    });
  return sorted.take(limit).toList(growable: false);
}

/// Albums of [tracks] sorted by title.
///
/// Tracks without an album name are skipped: they belong to no album card.
List<HomeAlbum> libraryAlbums(List<Track> tracks) {
  final grouped = <String, List<Track>>{};
  for (final track in tracks) {
    final album = track.album?.trim();
    if (album == null || album.isEmpty) continue;
    final key = '${track.artist ?? ''}\u0000$album';
    (grouped[key] ??= []).add(track);
  }

  final albums =
      [
        for (final group in grouped.values)
          HomeAlbum(
            title: group.first.album!.trim(),
            artist: group.first.artist,
            tracks: group,
            artworkRef: _firstArtwork(group),
          ),
      ]..sort(
        (left, right) =>
            left.title.toLowerCase().compareTo(right.title.toLowerCase()),
      );
  return albums;
}

int _byPlayCount(
  (int, Track) left,
  (int, Track) right,
  Map<String, int> playCounts, {
  required bool descending,
}) {
  final leftPlays = playCounts[left.$2.id] ?? 0;
  final rightPlays = playCounts[right.$2.id] ?? 0;
  final diff = descending
      ? rightPlays.compareTo(leftPlays)
      : leftPlays.compareTo(rightPlays);
  return diff != 0 ? diff : left.$1.compareTo(right.$1);
}

ArtworkRef? _firstArtwork(List<Track> tracks) {
  for (final track in tracks) {
    final artwork = track.artworkRef;
    if (artwork != null) return artwork;
  }
  return null;
}

/// First four distinct covers of [tracks], for a mix collage.
List<ArtworkRef> _collageArtworks(List<Track> tracks) {
  final found = <ArtworkRef>[];
  final seen = <String>{};
  for (final track in tracks) {
    final artwork = track.artworkRef;
    if (artwork == null || !seen.add(artwork.hash)) continue;
    found.add(artwork);
    if (found.length == 4) break;
  }
  return found;
}
