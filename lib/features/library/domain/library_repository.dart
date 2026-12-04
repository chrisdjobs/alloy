import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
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

/// Library-facing view of the music sources.
///
/// The UI reads tracks as a stream and asks for scans; it never talks to a
/// source or to the database directly.
abstract interface class LibraryRepository
    implements PlayRecorder, TrackLookup {
  /// Emits the stored tracks on subscribe and after every change.
  Stream<List<Track>> tracksStream();

  /// Deletes [track] from the library.
  ///
  /// Removes the stored row and the file behind a local track. When [keepId]
  /// is given, the favorite flag, playlist entries, play history, skips and
  /// lyric translations of [track] move to that track, so removing a duplicate
  /// copy does not lose them. Completes with [Err] when the file cannot be
  /// removed; the row is kept in that case so the library never points at a
  /// file that is still on disk.
  Future<Result<void>> deleteTrack(Track track, {String? keepId});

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

  /// Emits whenever a play is recorded, so history views can reload.
  Stream<void> get playHistoryChanges;

  /// Plays of every track since [from], keyed by track id.
  Future<Map<String, int>> playCounts(DateTime from);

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

  /// Ids of the tracks skipped between [from] and [to] that have no play
  /// recorded after their skip.
  ///
  /// These are the tracks a listener dropped and never returned to.
  Future<Set<String>> abandonedTrackIds(DateTime from, DateTime to);
}
