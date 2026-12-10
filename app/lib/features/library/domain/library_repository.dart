import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/lyrics_archive.dart';
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/play_recorder.dart';
import 'package:alloy/features/library/domain/track.dart';

/// Reads stored tracks by id.
///
/// It is the narrow dependency the player needs to restore a saved queue,
/// without pulling the whole library interface into the player feature.
abstract interface class TrackLookup {
  /// Returns the tracks with [ids] that still exist, in the requested order.
  Future<List<Track>> tracksByIds(List<String> ids);
}

/// [TrackLookup] that never finds a track; used when no library is wired.
final class NoopTrackLookup implements TrackLookup {
  /// Creates the lookup.
  const new();

  @override
  Future<List<Track>> tracksByIds(List<String> ids) async => const [];
}

/// One counted play in the listening history.
final class PlayRecord {
  /// Creates a play record.
  const new({required this.trackId, required this.playedAt});

  /// Track that was played.
  final String trackId;

  /// When the play was counted.
  final DateTime playedAt;
}

/// Library-facing view of the music sources.
///
/// The UI reads tracks as a stream and asks for scans; it never talks to a
/// source or to the database directly.
abstract interface class LibraryRepository
    implements PlayRecorder, TrackLookup {
  /// Emits the stored tracks on subscribe and after every change.
  Stream<List<Track>> tracksStream();

  /// Deletes [tracks] from the library.
  ///
  /// Removes the stored rows and the files behind the local tracks. The files
  /// go to the platform in one call, so Android can ask for the whole batch
  /// once. When [keepByTrack] maps a deleted id to a surviving copy, the
  /// favorite flag, playlist entries, play history, skips and lyric
  /// translations of that track move to the survivor, so removing a duplicate
  /// does not lose them. Completes with the ids that were removed; copies the
  /// platform refused to delete keep their rows, so the library never points
  /// at a file that is still on disk.
  Future<Result<Set<String>>> deleteTracks(
    Iterable<Track> tracks, {
    Map<String, String?> keepByTrack = const {},
  });

  /// Stores the editable metadata of [track] over the existing row.
  ///
  /// Only the fields the listener can edit (title, artist, album, album
  /// artist, genre, year, track and disc numbers) change; encoding data,
  /// artwork and history stay as they were.
  Future<Result<void>> updateTrack(Track track);

  /// Renames [artist] across every track credited to it.
  ///
  /// Artists are derived from the tracks, so the change lives on the tracks.
  Future<Result<void>> updateArtist(Artist artist, String newName);

  /// Stores the editable fields of [album] on every one of its tracks.
  ///
  /// Albums are derived from the tracks, so the change lives on the tracks.
  Future<Result<void>> updateAlbum(
    Album album, {
    required String title,
    String? albumArtist,
    String? genre,
    int? year,
  });

  /// Stores [ref] as the cover of [trackId], replacing the embedded one.
  ///
  /// The picked image lives in the app; the audio file is never rewritten and
  /// the choice survives rescans.
  Future<Result<void>> setTrackCover(String trackId, ArtworkRef ref);

  /// Every track that has lyrics stored, translations included.
  ///
  /// The lyrics are the ones the scan read from the tags plus the online hits
  /// Alloy saved, so a profile can carry them to another device.
  Future<List<StoredLyrics>> storedLyrics();

  /// Stores the lyrics and translations this library does not have yet.
  ///
  /// Lyrics already on the device win, except that timed lyrics replace plain
  /// ones. A translation is only stored when its source hash matches the final
  /// lyrics, so a stale cache never comes back.
  Future<Result<LyricsRestoreReport>> restoreLyrics(
    Iterable<StoredLyrics> entries,
  );

  /// Hides or shows [trackId] in the library browse.
  ///
  /// A hidden track keeps its row, playlists and history, so showing it again
  /// restores it everywhere.
  Future<Result<void>> setTrackHiddenFromLibrary(String trackId, bool hidden);

  /// Hides or shows [trackId] in the statistics.
  ///
  /// A hidden track keeps its play history; the statistics just stop counting
  /// it until it is shown again.
  Future<Result<void>> setTrackHiddenFromStatistics(
    String trackId,
    bool hidden,
  );

  /// Pins or unpins [trackId] on top of the tracks list.
  ///
  /// The flag lives on the track row, so a rescan keeps it.
  Future<Result<void>> setTrackPinned(String trackId, bool pinned);

  /// Emits the distinct artists of the stored tracks, sorted by name.
  Stream<List<Artist>> artistsStream();

  /// Emits the distinct albums of the stored tracks, sorted by title.
  Stream<List<Album>> albumsStream();

  /// Emits scan progress for the whole session.
  Stream<ScanProgress> get scanProgress;

  /// Opens the folder picker and scans the chosen folder.
  ///
  /// Completes with [Ok] when the scan finished or the picker was cancelled.
  Future<Result<void>> scanFolder();

  /// Rescans the last chosen folder without opening the picker.
  ///
  /// Falls back to [scanFolder] when no folder has been chosen yet.
  Future<Result<void>> triggerScan();

  /// Whether the platform indexes the whole device for audio.
  bool get supportsDeviceScan;

  /// Scans every audio file of the device, skipping [excludedFolders].
  ///
  /// Completes with [Ok] when the scan finished.
  Future<Result<void>> scanDevice({
    Iterable<String> excludedFolders = const [],
  });

  /// Emits whenever a play, start or completion is recorded, so history
  /// views can reload.
  Stream<void> get playHistoryChanges;

  /// Every counted play, oldest first.
  ///
  /// Tracks hidden from the statistics are left out, like the other history
  /// readers.
  Future<List<PlayRecord>> playHistory();

  /// Stores the plays in [records] that are not in the history yet.
  ///
  /// Used when a profile from another device brings its listening history: an
  /// existing play is never duplicated or removed. Completes with how many
  /// plays were added.
  Future<Result<int>> restorePlayHistory(Iterable<PlayRecord> records);

  /// Plays of every track since [from], keyed by track id.
  Future<Map<String, int>> playCounts(DateTime from);

  /// Number of plays ever recorded for [trackId].
  Future<int> playCount(String trackId);

  /// Plays per local day between [from] and [to], keyed by midnight of the day.
  Future<Map<DateTime, int>> dailyPlays(DateTime from, DateTime to);

  /// Records one skip of [trackId].
  ///
  /// A skip is a track left before the play threshold. Discover uses it to
  /// find tracks that were abandoned months ago and never heard again.
  Future<void> recordSkip(String trackId);

  /// Ids of the tracks with at least one counted play since [from].
  Future<Set<String>> playedTrackIds(DateTime from);

  /// Ids of the tracks with no counted play ever.
  Future<Set<String>> neverPlayedTrackIds();

  /// Ids of the tracks that started sounding but never reached the end.
  ///
  /// A track with a completion is finished, so it belongs to neither this set
  /// nor [unfinishedTrackIds].
  Future<Set<String>> passedTrackIds();

  /// Ids of the tracks played past the threshold but never finished.
  ///
  /// A started track belongs to [passedTrackIds] even when it also passed the
  /// threshold, so both sets never overlap.
  Future<Set<String>> unfinishedTrackIds();

  /// Ids of the tracks skipped between [from] and [to] that have no play
  /// recorded after their skip.
  ///
  /// These are the tracks a listener dropped and never returned to.
  Future<Set<String>> abandonedTrackIds(DateTime from, DateTime to);
}
