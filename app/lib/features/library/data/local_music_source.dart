import 'dart:math';

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/platform/device_audio_files.dart';
import 'package:alloy/core/platform/local_audio_files.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:alloy/features/library/domain/device_scan_exclusions.dart';
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:drift/drift.dart';

/// [MusicSource] that scans folders on the local file system.
///
/// Tags are read off the UI thread by [LocalAudioFiles] and written in batches
/// so a 10k-track folder does not lock the database per file.
final class LocalMusicSource implements MusicSource {
  /// Creates the source around the library [database] and file [files].
  ///
  /// [deviceFiles] is set on platforms with a media index (Android); without
  /// it the source only scans folders.
  new({required this.database, required this.files, this.deviceFiles});

  /// Source id stored on every local track.
  static const sourceId = 'local';

  /// Files written per database batch.
  static const _writeBatchSize = 50;

  /// Library database that stores the scanned tracks.
  final AppDatabase database;

  /// Reader for audio files on this platform.
  final LocalAudioFiles files;

  /// Media index of the whole device, when the platform has one.
  final DeviceAudioFiles? deviceFiles;

  @override
  String get id => sourceId;

  @override
  bool get supportsDeviceScan => deviceFiles != null;

  @override
  Stream<ScanProgress> scan(String folderPath) async* {
    yield* _scanPaths(await files.listAudioFiles(folderPath));
  }

  @override
  Stream<ScanProgress> scanDevice({
    Iterable<String> excludedFolders = const [],
  }) async* {
    final device = deviceFiles;
    if (device == null) {
      throw UnsupportedError('This platform has no device audio index');
    }
    final paths = [
      for (final path in await device.listAudioFiles())
        if (!isExcludedMusicPath(path, extraFolders: excludedFolders)) path,
    ];
    yield* _scanPaths(paths);
  }

  Stream<ScanProgress> _scanPaths(List<String> paths) async* {
    if (paths.isEmpty) {
      yield const ScanProgress(filesFound: 0, filesRead: 0, isComplete: true);
      return;
    }

    yield ScanProgress(filesFound: paths.length, filesRead: 0);
    var read = 0;
    for (var start = 0; start < paths.length; start += _writeBatchSize) {
      final batch = paths.sublist(
        start,
        min(start + _writeBatchSize, paths.length),
      );
      final tags = await files.readTags(batch);
      await database.batch((batch) {
        batch.insertAllOnConflictUpdate(database.tracks, [
          for (final tag in tags) _toCompanion(tag),
        ]);
      });
      read += tags.length;
      yield ScanProgress(
        filesFound: paths.length,
        filesRead: read,
        isComplete: read >= paths.length,
      );
    }
  }

  @override
  Stream<List<Track>> listTracks() {
    final query = database.select(database.tracks)
      ..where((row) => row.isHiddenFromLibrary.equals(false))
      ..orderBy([
        (row) => OrderingTerm(expression: row.title.collate(Collate.noCase)),
      ]);
    return query.watch().map(
      (rows) => rows.map(_toTrack).toList(growable: false),
    );
  }

  @override
  Future<List<Track>> tracksByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    // SQLite caps the variables of one statement; large queues are read in
    // chunks and reassembled in the requested order.
    const chunkSize = 500;
    final byId = <String, Track>{};
    for (var start = 0; start < ids.length; start += chunkSize) {
      final chunk = ids.sublist(start, min(start + chunkSize, ids.length));
      final query = database.select(database.tracks)
        ..where((row) => row.id.isIn(chunk));
      final rows = await query.get();
      for (final row in rows) {
        byId[row.id] = _toTrack(row);
      }
    }
    return [for (final id in ids) ?byId[id]];
  }

  @override
  Uri resolveUri(Track track) => Uri.file(track.sourceItemId);

  TracksCompanion _toCompanion(LocalAudioTags tags) {
    return TracksCompanion.insert(
      id: '$sourceId:${tags.path}',
      sourceId: sourceId,
      sourceItemId: tags.path,
      title: tags.title,
      artist: Value(tags.artist),
      album: Value(tags.album),
      albumArtist: Value(tags.albumArtist),
      genre: Value(tags.genre),
      year: Value(tags.year),
      trackNumber: Value(tags.trackNumber),
      trackTotal: Value(tags.trackTotal),
      discNumber: Value(tags.discNumber),
      durationMs: Value(tags.durationMs),
      sampleRateHz: Value(tags.sampleRateHz),
      bitrateKbps: Value(tags.bitrateKbps),
      format: Value(tags.format),
      fileSize: Value(tags.fileSize),
      artworkRef: Value(tags.artworkRef),
      // Lyrics read from a file with none stay absent, so a rescan keeps the
      // online lyrics already stored for the track.
      lyrics: tags.lyrics == null ? const Value.absent() : Value(tags.lyrics),
      // dateAdded is absent so a rescan keeps the original value.
    );
  }

  Track _toTrack(TrackRow row) {
    return Track(
      id: row.id,
      sourceId: row.sourceId,
      sourceItemId: row.sourceItemId,
      title: row.title,
      artist: row.artist,
      album: row.album,
      albumArtist: row.albumArtist,
      genre: row.genre,
      year: row.year,
      trackNumber: row.trackNumber,
      trackTotal: row.trackTotal,
      discNumber: row.discNumber,
      durationMs: row.durationMs,
      // A cover picked in the editor wins over the embedded one.
      artworkRef: switch (row.customArtworkRef ?? row.artworkRef) {
        final hash? => ArtworkRef(hash),
        null => null,
      },
      sampleRateHz: row.sampleRateHz,
      bitrateKbps: row.bitrateKbps,
      format: row.format,
      fileSize: row.fileSize,
      lyrics: row.lyrics,
      dateAdded: row.dateAdded,
      isFavorite: row.isFavorite,
      isHiddenFromLibrary: row.isHiddenFromLibrary,
      isHiddenFromStatistics: row.isHiddenFromStatistics,
      isPinned: row.isPinned,
    );
  }
}
