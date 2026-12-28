import 'dart:async';

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/lyrics_archive.dart';
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';

/// In-memory [LibraryRepository] for notifier and widget tests.
final class FakeLibraryRepository implements LibraryRepository {
  final _tracks = StreamController<List<Track>>.broadcast();
  final _progress = StreamController<ScanProgress>.broadcast();

  /// Tracks emitted to new subscribers.
  List<Track> tracks = const [];

  /// Result returned by [scanFolder].
  Result<void> scanFolderResult = const Ok<void>(null);

  /// Result returned by [triggerScan].
  Result<void> triggerScanResult = const Ok<void>(null);

  /// Number of [scanFolder] calls.
  int scanFolderCalls = 0;

  /// Number of [triggerScan] calls.
  int triggerScanCalls = 0;

  @override
  bool supportsDeviceScan = true;

  /// Result returned by [scanDevice].
  Result<void> scanDeviceResult = const Ok<void>(null);

  /// Number of [scanDevice] calls.
  int scanDeviceCalls = 0;

  /// Folders passed to the last [scanDevice].
  Iterable<String> scanDeviceExcludedFolders = const [];

  @override
  Future<Result<void>> scanDevice({
    Iterable<String> excludedFolders = const [],
  }) async {
    scanDeviceCalls++;
    scanDeviceExcludedFolders = excludedFolders;
    return scanDeviceResult;
  }

  /// Whether [dispose] ran.
  bool disposed = false;

  /// When true, [tracksStream] never emits the initial tracks.
  bool neverEmits = false;

  /// When set, [tracksStream] fails before emitting anything.
  Object? initialError;

  @override
  Stream<List<Track>> tracksStream() async* {
    if (initialError != null) {
      yield* Stream.error(initialError!);
      return;
    }
    if (!neverEmits) yield tracks;
    yield* _tracks.stream;
  }

  @override
  Future<List<Track>> tracksByIds(List<String> ids) async {
    final byId = {for (final track in tracks) track.id: track};
    return [for (final id in ids) ?byId[id]];
  }

  @override
  Future<Result<Set<String>>> deleteTracks(
    Iterable<Track> tracks, {
    Map<String, String?> keepByTrack = const {},
  }) async {
    final ids = {for (final track in tracks) track.id};
    emitTracks([
      for (final existing in this.tracks)
        if (!ids.contains(existing.id)) existing,
    ]);
    return Ok(ids);
  }

  @override
  Future<Result<void>> updateTrack(Track track) async {
    emitTracks([
      for (final existing in tracks)
        if (existing.id == track.id) track else existing,
    ]);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> updateArtist(Artist artist, String newName) async {
    emitTracks([
      for (final existing in tracks)
        if (existing.artist != null && artistKey(existing.artist!) == artist.id)
          existing.copyWith(artist: newName)
        else
          existing,
    ]);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> updateAlbum(
    Album album, {
    required String title,
    String? albumArtist,
    String? genre,
    int? year,
  }) async {
    emitTracks([
      for (final existing in tracks)
        if (existing.album != null &&
            albumKey(
                  albumArtist: existing.albumArtist,
                  artist: existing.artist,
                  title: existing.album!,
                ) ==
                album.id)
          existing.copyWith(
            album: title,
            albumArtist: albumArtist,
            genre: genre,
            year: year,
          )
        else
          existing,
    ]);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setTrackCover(String trackId, ArtworkRef ref) async {
    emitTracks([
      for (final existing in tracks)
        if (existing.id == trackId)
          existing.copyWith(artworkRef: ref)
        else
          existing,
    ]);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setTrackHiddenFromLibrary(
    String trackId,
    bool hidden,
  ) async {
    emitTracks([
      for (final existing in tracks)
        if (existing.id == trackId)
          existing.copyWith(isHiddenFromLibrary: hidden)
        else
          existing,
    ]);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setTrackHiddenFromStatistics(
    String trackId,
    bool hidden,
  ) async {
    emitTracks([
      for (final existing in tracks)
        if (existing.id == trackId)
          existing.copyWith(isHiddenFromStatistics: hidden)
        else
          existing,
    ]);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> setTrackPinned(String trackId, bool pinned) async {
    emitTracks([
      for (final existing in tracks)
        if (existing.id == trackId)
          existing.copyWith(isPinned: pinned)
        else
          existing,
    ]);
    return const Ok<void>(null);
  }

  @override
  Stream<List<Artist>> artistsStream() => tracksStream().map(artistsFromTracks);

  @override
  Stream<List<Album>> albumsStream() => tracksStream().map(albumsFromTracks);

  @override
  Stream<ScanProgress> get scanProgress => _progress.stream;

  @override
  Future<Result<void>> scanFolder() async {
    scanFolderCalls++;
    return scanFolderResult;
  }

  @override
  Future<Result<void>> triggerScan() async {
    triggerScanCalls++;
    return triggerScanResult;
  }

  /// Plays recorded through [recordPlay], keyed by track id.
  final Map<String, int> recordedPlays = {};

  final _playHistoryChanges = StreamController<void>.broadcast();

  @override
  Stream<void> get playHistoryChanges => _playHistoryChanges.stream;

  /// Value returned by [playCounts].
  Map<String, int> playCountsResult = const {};

  /// Value returned by [dailyPlays].
  Map<DateTime, int> dailyPlaysResult = const {};

  @override
  Future<void> recordPlay(String trackId) async {
    recordedPlays.update(trackId, (count) => count + 1, ifAbsent: () => 1);
    _playHistoryChanges.add(null);
  }

  /// Starts recorded through [recordStart], keyed by track id.
  final Map<String, int> recordedStarts = {};

  /// Completions recorded through [recordComplete], keyed by track id.
  final Map<String, int> recordedCompletions = {};

  @override
  Future<void> recordStart(String trackId) async {
    recordedStarts.update(trackId, (count) => count + 1, ifAbsent: () => 1);
    _playHistoryChanges.add(null);
  }

  @override
  Future<void> recordComplete(String trackId) async {
    recordedCompletions.update(
      trackId,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    _playHistoryChanges.add(null);
  }

  @override
  Future<Map<String, int>> playCounts(DateTime from) async => playCountsResult;

  @override
  Future<int> playCount(String trackId) async => recordedPlays[trackId] ?? 0;

  /// Value returned by [playHistory].
  List<PlayRecord> playHistoryResult = const [];

  /// Plays restored through [restorePlayHistory].
  final List<PlayRecord> restoredPlays = [];

  @override
  Future<List<PlayRecord>> playHistory() async => playHistoryResult;

  @override
  Future<Result<int>> restorePlayHistory(Iterable<PlayRecord> records) async {
    final incoming = [...records];
    restoredPlays.addAll(incoming);
    for (final record in incoming) {
      recordedPlays.update(
        record.trackId,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    return Ok(incoming.length);
  }

  /// Value returned by [storedLyrics].
  List<StoredLyrics> storedLyricsResult = const [];

  /// Lyrics restored through [restoreLyrics].
  final List<StoredLyrics> restoredLyrics = [];

  @override
  Future<List<StoredLyrics>> storedLyrics() async => storedLyricsResult;

  @override
  Future<Result<LyricsRestoreReport>> restoreLyrics(
    Iterable<StoredLyrics> entries,
  ) async {
    final incoming = [...entries];
    restoredLyrics.addAll(incoming);
    return Ok(
      LyricsRestoreReport(
        lyrics: incoming.length,
        translations: incoming.fold(
          0,
          (count, entry) => count + entry.translations.length,
        ),
      ),
    );
  }

  @override
  Future<Map<DateTime, int>> dailyPlays(DateTime from, DateTime to) async =>
      dailyPlaysResult;

  /// Skips recorded through [recordSkip], keyed by track id.
  final Map<String, int> recordedSkips = {};

  /// Value returned by [playedTrackIds].
  Set<String> playedTrackIdsResult = const {};

  /// Value returned by [abandonedTrackIds].
  Set<String> abandonedTrackIdsResult = const {};

  /// Value returned by [neverPlayedTrackIds].
  Set<String> neverPlayedTrackIdsResult = const {};

  /// Value returned by [passedTrackIds].
  Set<String> passedTrackIdsResult = const {};

  /// Value returned by [unfinishedTrackIds].
  Set<String> unfinishedTrackIdsResult = const {};

  @override
  Future<void> recordSkip(String trackId) async {
    recordedSkips.update(trackId, (count) => count + 1, ifAbsent: () => 1);
  }

  @override
  Future<Set<String>> playedTrackIds(DateTime from) async =>
      playedTrackIdsResult;

  @override
  Future<Set<String>> neverPlayedTrackIds() async => neverPlayedTrackIdsResult;

  @override
  Future<Set<String>> passedTrackIds() async => passedTrackIdsResult;

  @override
  Future<Set<String>> unfinishedTrackIds() async => unfinishedTrackIdsResult;

  @override
  Future<Set<String>> abandonedTrackIds(DateTime from, DateTime to) async =>
      abandonedTrackIdsResult;

  /// Replaces the current tracks and emits them to subscribers.
  void emitTracks(List<Track> next) {
    tracks = List.unmodifiable(next);
    _tracks.add(tracks);
  }

  /// Emits a scan progress event.
  void emitScanProgress(ScanProgress progress) => _progress.add(progress);

  /// Emits an error on the track stream.
  void emitError(Object error, [StackTrace? stackTrace]) =>
      _tracks.addError(error, stackTrace);

  /// Releases the controllers.
  Future<void> dispose() async {
    disposed = true;
    await _tracks.close();
    await _progress.close();
    await _playHistoryChanges.close();
  }
}
