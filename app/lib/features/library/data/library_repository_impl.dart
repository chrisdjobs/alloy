import 'dart:async';
import 'dart:convert';

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/audio_permission.dart';
import 'package:alloy/core/platform/folder_picker.dart';
import 'package:alloy/core/platform/folder_store.dart';
import 'package:alloy/core/platform/local_audio_files.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/lyrics_archive.dart';
import 'package:alloy/features/library/domain/lyrics_parser.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

/// [LibraryRepository] backed by one [MusicSource] and the platform pickers.
final class LibraryRepositoryImpl implements LibraryRepository {
  /// Creates the repository.
  new({
    required this.database,
    required this.source,
    required this.files,
    required this.folderPicker,
    required this.permission,
    required this.folderStore,
  });

  /// Local database that stores the library and its play history.
  final AppDatabase database;

  /// Source that scans and stores tracks.
  final MusicSource source;

  /// Files behind the tracks; used to delete them from disk.
  final LocalAudioFiles files;

  /// Picker for the music folder.
  final FolderPicker folderPicker;

  /// Runtime permission needed before reading audio files.
  final AudioPermission permission;

  /// Remembers the scanned folder, so a restart can rescan without the picker.
  final FolderStore folderStore;

  final _scanProgress = StreamController<ScanProgress>.broadcast();
  final _playHistoryChanges = StreamController<void>.broadcast();
  String? _lastFolder;
  bool _scanning = false;

  @override
  Stream<List<Track>> tracksStream() => source.listTracks();

  @override
  Future<Result<Set<String>>> deleteTracks(
    Iterable<Track> tracks, {
    Map<String, String?> keepByTrack = const {},
  }) async {
    final deleting = tracks.toList();
    if (deleting.isEmpty) return const Ok(<String>{});

    final remaining = <String>{};
    try {
      remaining.addAll(
        await files.deleteFiles({
          for (final track in deleting) track.sourceItemId,
        }),
      );
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not delete the track files',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }

    final deleted = {
      for (final track in deleting)
        if (!remaining.contains(track.sourceItemId)) track.id,
    };
    try {
      for (final track in deleting) {
        if (!deleted.contains(track.id)) continue;
        await _deleteStoredData(track, keepByTrack[track.id]);
      }
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not remove the tracks from the library',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
    return Ok(deleted);
  }

  /// Moves what points at [track] to [keepId] and deletes its row.
  ///
  /// Without a surviving copy the dependent rows are removed with it, so the
  /// database never keeps playlists, history or translations of a track that
  /// no longer exists.
  Future<void> _deleteStoredData(Track track, String? keepId) {
    final successor = keepId == track.id ? null : keepId;
    return database.transaction(() async {
      if (successor == null) {
        await (database.delete(
          database.playlistTracks,
        )..where((row) => row.trackId.equals(track.id))).go();
        await (database.delete(
          database.playHistory,
        )..where((row) => row.trackId.equals(track.id))).go();
        await (database.delete(
          database.trackStarts,
        )..where((row) => row.trackId.equals(track.id))).go();
        await (database.delete(
          database.trackCompletions,
        )..where((row) => row.trackId.equals(track.id))).go();
        await (database.delete(
          database.skips,
        )..where((row) => row.trackId.equals(track.id))).go();
        await (database.delete(
          database.lyricsTranslations,
        )..where((row) => row.trackId.equals(track.id))).go();
      } else {
        if (track.isFavorite) {
          await (database.update(database.tracks)
                ..where((row) => row.id.equals(successor)))
              .write(const TracksCompanion(isFavorite: Value(true)));
        }

        // A list that already holds the surviving copy keeps its position;
        // the membership of the deleted copy is dropped below.
        final memberships = await (database.select(
          database.playlistTracks,
        )..where((row) => row.trackId.equals(track.id))).get();
        for (final membership in memberships) {
          await database
              .into(database.playlistTracks)
              .insert(
                PlaylistTracksCompanion.insert(
                  playlistId: membership.playlistId,
                  trackId: successor,
                  position: membership.position,
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
        await (database.delete(
          database.playlistTracks,
        )..where((row) => row.trackId.equals(track.id))).go();

        await (database.update(database.playHistory)
              ..where((row) => row.trackId.equals(track.id)))
            .write(PlayHistoryCompanion(trackId: Value(successor)));
        await (database.update(database.trackStarts)
              ..where((row) => row.trackId.equals(track.id)))
            .write(TrackStartsCompanion(trackId: Value(successor)));
        await (database.update(database.trackCompletions)
              ..where((row) => row.trackId.equals(track.id)))
            .write(TrackCompletionsCompanion(trackId: Value(successor)));
        await (database.update(database.skips)
              ..where((row) => row.trackId.equals(track.id)))
            .write(SkipsCompanion(trackId: Value(successor)));

        final translations = await (database.select(
          database.lyricsTranslations,
        )..where((row) => row.trackId.equals(track.id))).get();
        for (final translation in translations) {
          await database
              .into(database.lyricsTranslations)
              .insert(
                LyricsTranslationsCompanion.insert(
                  trackId: successor,
                  language: translation.language,
                  lyricsHash: translation.lyricsHash,
                  translation: translation.translation,
                  lineCount: translation.lineCount,
                  updatedAt: Value(translation.updatedAt),
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
        await (database.delete(
          database.lyricsTranslations,
        )..where((row) => row.trackId.equals(track.id))).go();
      }

      await (database.delete(
        database.tracks,
      )..where((row) => row.id.equals(track.id))).go();
    });
  }

  @override
  Future<Result<void>> updateTrack(Track track) async {
    try {
      await (database.update(
        database.tracks,
      )..where((row) => row.id.equals(track.id))).write(
        TracksCompanion(
          title: Value(track.title),
          artist: Value(track.artist),
          album: Value(track.album),
          albumArtist: Value(track.albumArtist),
          genre: Value(track.genre),
          year: Value(track.year),
          trackNumber: Value(track.trackNumber),
          trackTotal: Value(track.trackTotal),
          discNumber: Value(track.discNumber),
        ),
      );
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the track changes',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> updateArtist(Artist artist, String newName) async {
    try {
      await database.transaction(() async {
        final rows = await database.select(database.tracks).get();
        for (final row in rows) {
          final name = row.artist;
          if (name == null || artistKey(name) != artist.id) continue;
          await (database.update(database.tracks)
                ..where((track) => track.id.equals(row.id)))
              .write(TracksCompanion(artist: Value(newName)));
        }
      });
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the artist changes',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> updateAlbum(
    Album album, {
    required String title,
    String? albumArtist,
    String? genre,
    int? year,
  }) async {
    try {
      await database.transaction(() async {
        final rows = await database.select(database.tracks).get();
        for (final row in rows) {
          final rowTitle = row.album;
          if (rowTitle == null ||
              albumKey(
                    albumArtist: row.albumArtist,
                    artist: row.artist,
                    title: rowTitle,
                  ) !=
                  album.id) {
            continue;
          }
          await (database.update(
            database.tracks,
          )..where((track) => track.id.equals(row.id))).write(
            TracksCompanion(
              album: Value(title),
              albumArtist: Value(albumArtist),
              genre: Value(genre),
              year: Value(year),
            ),
          );
        }
      });
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the album changes',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> setTrackCover(String trackId, ArtworkRef ref) async {
    try {
      await (database.update(database.tracks)
            ..where((row) => row.id.equals(trackId)))
          .write(TracksCompanion(customArtworkRef: Value(ref.hash)));
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the track cover',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> setTrackHiddenFromLibrary(
    String trackId,
    bool hidden,
  ) async {
    try {
      await (database.update(database.tracks)
            ..where((row) => row.id.equals(trackId)))
          .write(TracksCompanion(isHiddenFromLibrary: Value(hidden)));
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the track visibility',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> setTrackHiddenFromStatistics(
    String trackId,
    bool hidden,
  ) async {
    try {
      await (database.update(database.tracks)
            ..where((row) => row.id.equals(trackId)))
          .write(TracksCompanion(isHiddenFromStatistics: Value(hidden)));
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the track statistics visibility',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> setTrackPinned(String trackId, bool pinned) async {
    try {
      await (database.update(database.tracks)
            ..where((row) => row.id.equals(trackId)))
          .write(TracksCompanion(isPinned: Value(pinned)));
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not save the pinned track',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<List<Track>> tracksByIds(List<String> ids) => source.tracksByIds(ids);

  @override
  Stream<List<Artist>> artistsStream() => tracksStream().map(artistsFromTracks);

  @override
  Stream<List<Album>> albumsStream() => tracksStream().map(albumsFromTracks);

  @override
  Stream<ScanProgress> get scanProgress => _scanProgress.stream;

  @override
  Future<Result<void>> scanFolder() async {
    final String? folder;
    try {
      folder = await folderPicker.pickFolder();
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not open the folder picker',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
    if (folder == null) return const Ok<void>(null);
    return await _scan(folder);
  }

  @override
  Future<Result<void>> triggerScan() async {
    final remembered = _lastFolder ?? await folderStore.read();
    if (remembered == null) return await scanFolder();
    final result = await _scan(remembered);
    // A folder that no longer exists must not trap every rescan; forget it so
    // the next tap opens the picker again.
    if (result.failureOrNull is IoFailure) {
      _lastFolder = null;
      await folderStore.clear();
    }
    return result;
  }

  @override
  bool get supportsDeviceScan => source.supportsDeviceScan;

  @override
  Future<Result<void>> scanDevice({
    Iterable<String> excludedFolders = const [],
  }) {
    if (!source.supportsDeviceScan) {
      return Future.value(
        const Err(Failure.unknown(message: 'Device scan is not supported')),
      );
    }
    return _runScan(() => source.scanDevice(excludedFolders: excludedFolders));
  }

  /// Releases the progress and play-history streams.
  Future<void> dispose() async {
    await _scanProgress.close();
    await _playHistoryChanges.close();
  }

  @override
  Stream<void> get playHistoryChanges => _playHistoryChanges.stream;

  @override
  Future<List<PlayRecord>> playHistory() async {
    final hidden = await _hiddenFromStatisticsIds();
    final rows = await (database.select(
      database.playHistory,
    )..orderBy([(row) => OrderingTerm.asc(row.playedAt)])).get();
    return [
      for (final row in rows)
        if (!hidden.contains(row.trackId))
          PlayRecord(trackId: row.trackId, playedAt: row.playedAt),
    ];
  }

  @override
  Future<Result<int>> restorePlayHistory(Iterable<PlayRecord> records) async {
    final incoming = [...records];
    if (incoming.isEmpty) return const Ok(0);
    try {
      final trackIds = {for (final record in incoming) record.trackId};
      final existing = await (database.select(
        database.playHistory,
      )..where((row) => row.trackId.isIn(trackIds))).get();
      final known = {
        for (final row in existing) _playKey(row.trackId, row.playedAt),
      };
      final missing = <PlayHistoryCompanion>[];
      for (final (index, record) in incoming.indexed) {
        if (!known.add(_playKey(record.trackId, record.playedAt))) continue;
        missing.add(
          PlayHistoryCompanion.insert(
            // The timestamp keeps a restored play distinct from a local one
            // recorded at the same microsecond, which cannot happen in
            // practice anyway.
            id:
                '${record.trackId}:restored:'
                '${record.playedAt.microsecondsSinceEpoch}:$index',
            trackId: record.trackId,
            playedAt: Value(record.playedAt),
          ),
        );
      }
      if (missing.isEmpty) return const Ok(0);
      await database.batch((batch) {
        batch.insertAll(database.playHistory, missing);
      });
      if (!_playHistoryChanges.isClosed) _playHistoryChanges.add(null);
      return Ok(missing.length);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not restore the play history',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Identity of one play, so an import never stores it twice.
  String _playKey(String trackId, DateTime playedAt) =>
      '$trackId@${playedAt.microsecondsSinceEpoch}';

  @override
  Future<List<StoredLyrics>> storedLyrics() async {
    final rows = await database
        .customSelect(
          'SELECT id, lyrics FROM tracks '
          "WHERE lyrics IS NOT NULL AND TRIM(lyrics) <> ''",
        )
        .get();
    if (rows.isEmpty) return const [];
    final translations = await database
        .select(database.lyricsTranslations)
        .get();
    final byTrack = <String, List<StoredLyricsTranslation>>{};
    for (final row in translations) {
      byTrack
          .putIfAbsent(row.trackId, () => [])
          .add(
            StoredLyricsTranslation(
              language: row.language,
              lyricsHash: row.lyricsHash,
              lines: row.translation.split('\n'),
            ),
          );
    }
    return [
      for (final row in rows)
        StoredLyrics(
          trackId: row.read<String>('id'),
          text: row.read<String>('lyrics'),
          translations: byTrack[row.read<String>('id')] ?? const [],
        ),
    ];
  }

  @override
  Future<Result<LyricsRestoreReport>> restoreLyrics(
    Iterable<StoredLyrics> entries,
  ) async {
    final incoming = [...entries];
    if (incoming.isEmpty) return const Ok(LyricsRestoreReport());
    try {
      final ids = {for (final entry in incoming) entry.trackId};
      final rows = await (database.select(
        database.tracks,
      )..where((row) => row.id.isIn(ids))).get();
      final current = {for (final row in rows) row.id: row.lyrics};
      var restored = 0;
      var translations = 0;
      await database.transaction(() async {
        for (final entry in incoming) {
          if (!current.containsKey(entry.trackId)) continue;
          final existing = current[entry.trackId] ?? '';
          final finalText = _preferredLyrics(existing, entry.text);
          if (finalText.trim().isEmpty) continue;
          if (finalText != existing) {
            final changed =
                await (database.update(database.tracks)
                      ..where((row) => row.id.equals(entry.trackId)))
                    .write(TracksCompanion(lyrics: Value(finalText)));
            if (changed == 0) continue;
            current[entry.trackId] = finalText;
            restored++;
          }
          final hash = _lyricsHash(finalText);
          final seen = <String>{};
          final restoredTranslations = <LyricsTranslationsCompanion>[];
          for (final translation in entry.translations) {
            final language = translation.language.trim();
            if (language.isEmpty ||
                translation.lines.isEmpty ||
                translation.lyricsHash != hash ||
                !seen.add('$language@$hash')) {
              continue;
            }
            restoredTranslations.add(
              LyricsTranslationsCompanion.insert(
                trackId: entry.trackId,
                language: language,
                lyricsHash: hash,
                translation: translation.lines
                    .map((line) => line ?? '')
                    .join('\n'),
                lineCount: translation.lines.length,
              ),
            );
          }
          if (restoredTranslations.isEmpty) continue;
          await database.batch((batch) {
            batch.insertAll(
              database.lyricsTranslations,
              restoredTranslations,
              mode: InsertMode.insertOrReplace,
            );
          });
          translations += restoredTranslations.length;
        }
      });
      return Ok(
        LyricsRestoreReport(lyrics: restored, translations: translations),
      );
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not restore the lyrics',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Lyrics to keep when [existing] and [imported] meet.
  ///
  /// What the new device already read wins, so an import never replaces a
  /// newer tag; timed lyrics do replace plain ones, like the lyrics resolver.
  String _preferredLyrics(String existing, String imported) {
    if (existing.trim().isEmpty) return imported;
    final local = parseLyrics(existing);
    final incoming = parseLyrics(imported);
    return !local.hasSynced && incoming.hasSynced ? imported : existing;
  }

  /// Hash the translation cache uses for [text].
  ///
  /// It is built from the parsed source lines, exactly like
  /// `CachedTranslationService`, so a restored translation is only stored when
  /// it still belongs to these lyrics.
  String _lyricsHash(String text) {
    final lyrics = parseLyrics(text);
    final lines = lyrics.hasSynced
        ? [for (final line in lyrics.synced) line.text]
        : lyrics.plain.split('\n');
    return sha256.convert(utf8.encode(lines.join('\n'))).toString();
  }

  @override
  Future<void> recordPlay(String trackId) async {
    await database
        .into(database.playHistory)
        .insert(
          PlayHistoryCompanion.insert(
            id: '$trackId:${DateTime.now().microsecondsSinceEpoch}',
            trackId: trackId,
          ),
        );
    if (!_playHistoryChanges.isClosed) _playHistoryChanges.add(null);
  }

  @override
  Future<void> recordStart(String trackId) async {
    await database
        .into(database.trackStarts)
        .insert(
          TrackStartsCompanion.insert(
            id: '$trackId:${DateTime.now().microsecondsSinceEpoch}',
            trackId: trackId,
          ),
        );
    if (!_playHistoryChanges.isClosed) _playHistoryChanges.add(null);
  }

  @override
  Future<void> recordComplete(String trackId) async {
    await database
        .into(database.trackCompletions)
        .insert(
          TrackCompletionsCompanion.insert(
            id: '$trackId:${DateTime.now().microsecondsSinceEpoch}',
            trackId: trackId,
          ),
        );
    if (!_playHistoryChanges.isClosed) _playHistoryChanges.add(null);
  }

  @override
  Future<Map<String, int>> playCounts(DateTime from) async {
    final hidden = await _hiddenFromStatisticsIds();
    final rows = await (database.select(
      database.playHistory,
    )..where((row) => row.playedAt.isBiggerOrEqualValue(from))).get();
    final counts = <String, int>{};
    for (final row in rows) {
      if (hidden.contains(row.trackId)) continue;
      counts.update(row.trackId, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  @override
  Future<int> playCount(String trackId) async {
    if ((await _hiddenFromStatisticsIds()).contains(trackId)) return 0;
    final rows = await database
        .customSelect(
          'SELECT COUNT(*) AS c FROM play_history WHERE track_id = ?',
          variables: [Variable.withString(trackId)],
        )
        .get();
    return rows.first.read<int>('c');
  }

  @override
  Future<Map<DateTime, int>> dailyPlays(DateTime from, DateTime to) async {
    final hidden = await _hiddenFromStatisticsIds();
    final rows =
        await (database.select(database.playHistory)..where(
              (row) =>
                  row.playedAt.isBiggerOrEqualValue(from) &
                  row.playedAt.isSmallerThanValue(to),
            ))
            .get();
    final counts = <DateTime, int>{};
    for (final row in rows) {
      if (hidden.contains(row.trackId)) continue;
      final local = row.playedAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      counts.update(day, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  @override
  Future<void> recordSkip(String trackId) async {
    await database
        .into(database.skips)
        .insert(
          SkipsCompanion.insert(
            id: '$trackId:${DateTime.now().microsecondsSinceEpoch}',
            trackId: trackId,
          ),
        );
  }

  @override
  Future<Set<String>> playedTrackIds(DateTime from) async {
    final hidden = await _hiddenFromStatisticsIds();
    final rows =
        await (database.selectOnly(database.playHistory)
              ..addColumns([database.playHistory.trackId])
              ..where(database.playHistory.playedAt.isBiggerOrEqualValue(from)))
            .get();
    return {
      for (final row in rows)
        if (!hidden.contains(row.read(database.playHistory.trackId)))
          row.read(database.playHistory.trackId)!,
    };
  }

  @override
  Future<Set<String>> neverPlayedTrackIds() async {
    final hidden = await _hiddenFromStatisticsIds();
    final played = database.selectOnly(database.playHistory)
      ..addColumns([database.playHistory.id])
      ..where(database.playHistory.trackId.equalsExp(database.tracks.id));
    final rows =
        await (database.selectOnly(database.tracks)
              ..addColumns([database.tracks.id])
              ..where(notExistsQuery(played)))
            .get();
    return {
      for (final row in rows)
        if (!hidden.contains(row.read(database.tracks.id)))
          row.read(database.tracks.id)!,
    };
  }

  @override
  Future<Set<String>> passedTrackIds() async {
    final hidden = await _hiddenFromStatisticsIds();
    final started = database.selectOnly(database.trackStarts)
      ..addColumns([database.trackStarts.id])
      ..where(database.trackStarts.trackId.equalsExp(database.tracks.id));
    final completed = database.selectOnly(database.trackCompletions)
      ..addColumns([database.trackCompletions.id])
      ..where(database.trackCompletions.trackId.equalsExp(database.tracks.id));
    final rows =
        await (database.selectOnly(database.tracks)
              ..addColumns([database.tracks.id])
              ..where(existsQuery(started) & notExistsQuery(completed)))
            .get();
    return {
      for (final row in rows)
        if (!hidden.contains(row.read(database.tracks.id)))
          row.read(database.tracks.id)!,
    };
  }

  @override
  Future<Set<String>> unfinishedTrackIds() async {
    final hidden = await _hiddenFromStatisticsIds();
    final played = database.selectOnly(database.playHistory)
      ..addColumns([database.playHistory.id])
      ..where(database.playHistory.trackId.equalsExp(database.tracks.id));
    final started = database.selectOnly(database.trackStarts)
      ..addColumns([database.trackStarts.id])
      ..where(database.trackStarts.trackId.equalsExp(database.tracks.id));
    final completed = database.selectOnly(database.trackCompletions)
      ..addColumns([database.trackCompletions.id])
      ..where(database.trackCompletions.trackId.equalsExp(database.tracks.id));
    // Passed wins over unfinished: a track that started and then passed the
    // threshold is offered as passed, not as both.
    final rows =
        await (database.selectOnly(database.tracks)
              ..addColumns([database.tracks.id])
              ..where(
                existsQuery(played) &
                    notExistsQuery(started) &
                    notExistsQuery(completed),
              ))
            .get();
    return {
      for (final row in rows)
        if (!hidden.contains(row.read(database.tracks.id)))
          row.read(database.tracks.id)!,
    };
  }

  @override
  Future<Set<String>> abandonedTrackIds(DateTime from, DateTime to) async {
    final hidden = await _hiddenFromStatisticsIds();
    // A skip only counts as abandoned while no play follows it, so the
    // condition is a NOT EXISTS over the play history of the same track.
    final playedAfter = database.selectOnly(database.playHistory)
      ..addColumns([database.playHistory.id])
      ..where(
        database.playHistory.trackId.equalsExp(database.skips.trackId) &
            database.playHistory.playedAt.isBiggerThan(
              database.skips.skippedAt,
            ),
      );
    final rows =
        await (database.selectOnly(database.skips)
              ..addColumns([database.skips.trackId])
              ..where(
                database.skips.skippedAt.isBiggerOrEqualValue(from) &
                    database.skips.skippedAt.isSmallerThanValue(to) &
                    notExistsQuery(playedAfter),
              ))
            .get();
    return {
      for (final row in rows)
        if (!hidden.contains(row.read(database.skips.trackId)))
          row.read(database.skips.trackId)!,
    };
  }

  /// Ids of the tracks the listener hid from the statistics.
  Future<Set<String>> _hiddenFromStatisticsIds() async {
    final rows =
        await (database.selectOnly(database.tracks)
              ..addColumns([database.tracks.id])
              ..where(database.tracks.isHiddenFromStatistics.equals(true)))
            .get();
    return {for (final row in rows) row.read(database.tracks.id)!};
  }

  Future<Result<void>> _scan(String folder) async {
    _lastFolder = folder;
    await folderStore.save(folder);
    return await _runScan(() => source.scan(folder));
  }

  /// Runs [start] behind the permission check and the progress stream.
  Future<Result<void>> _runScan(Stream<ScanProgress> Function() start) async {
    if (_scanning) {
      return const Err(
        Failure.unknown(message: 'A library scan is already running'),
      );
    }

    _scanning = true;
    try {
      final status = await permission.request();
      if (status != AudioPermissionStatus.granted) {
        return Err(
          Failure.permission(
            message: status == AudioPermissionStatus.permanentlyDenied
                ? 'Audio access was permanently denied'
                : 'Audio access was denied',
          ),
        );
      }

      var latest = const ScanProgress(filesFound: 0, filesRead: 0);
      try {
        await for (final progress in start()) {
          latest = progress;
          _scanProgress.add(progress);
        }
      } on Exception catch (error, stackTrace) {
        if (!latest.isComplete) {
          _scanProgress.add(latest.copyWith(isComplete: true));
        }
        return Err(
          Failure.io(
            message: 'Could not scan the library',
            cause: error,
            stackTrace: stackTrace,
          ),
        );
      }
      if (!latest.isComplete) {
        _scanProgress.add(latest.copyWith(isComplete: true));
      }
      return const Ok<void>(null);
    } finally {
      _scanning = false;
    }
  }
}
