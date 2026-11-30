import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/features/playlists/domain/playlist_repository.dart';
import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';

/// [PlaylistRepository] backed by the library SQLite database.
///
/// Lives in the library data layer because the database is owned by that
/// feature: playlists only expose their domain interface.
final class PlaylistRepositoryImpl implements PlaylistRepository {
  /// Creates the repository around the library [database].
  new({required this.database});

  /// Library database that stores the favorite flag and the custom lists.
  final AppDatabase database;

  @override
  Stream<List<Playlist>> playlistsStream() {
    final custom = _customPlaylistsStream();
    final favorites = _favoriteCountStream().map(
      (count) => count == 0
          ? const <Playlist>[]
          : [
              Playlist(
                id: Playlist.favoritesId,
                name: '',
                kind: PlaylistKind.favorites,
                trackCount: count,
              ),
            ],
    );
    return Rx.combineLatest2(
      favorites,
      custom,
      (favoriteList, customLists) => [...favoriteList, ...customLists],
    );
  }

  @override
  Stream<List<Track>> tracksStream(String playlistId) {
    if (playlistId == Playlist.favoritesId) {
      final query = database.select(database.tracks)
        ..where((row) => row.isFavorite.equals(true))
        ..orderBy([
          (row) => OrderingTerm(expression: row.title.collate(Collate.noCase)),
        ]);
      return query.watch().map(
        (rows) => rows.map(_toTrack).toList(growable: false),
      );
    }

    final query =
        database.select(database.tracks).join([
            innerJoin(
              database.playlistTracks,
              database.playlistTracks.trackId.equalsExp(database.tracks.id),
            ),
          ])
          ..where(database.playlistTracks.playlistId.equals(playlistId))
          ..orderBy([OrderingTerm.asc(database.playlistTracks.position)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows) _toTrack(row.readTable(database.tracks)),
      ],
    );
  }

  @override
  Stream<Set<String>> favoriteTrackIdsStream() {
    final query = database.selectOnly(database.tracks)
      ..addColumns([database.tracks.id])
      ..where(database.tracks.isFavorite.equals(true));
    return query.watch().map(
      (rows) => {for (final row in rows) row.read(database.tracks.id)!},
    );
  }

  @override
  Stream<Set<String>> membershipsStream(String trackId) {
    final query = database.selectOnly(database.playlistTracks)
      ..addColumns([database.playlistTracks.playlistId])
      ..where(database.playlistTracks.trackId.equals(trackId));
    return query.watch().map(
      (rows) => {
        for (final row in rows) row.read(database.playlistTracks.playlistId)!,
      },
    );
  }

  @override
  Future<Result<Playlist>> createPlaylist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Err(Failure.parse(message: 'A playlist needs a name'));
    }
    final playlist = Playlist(
      id: 'playlist:${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
    );
    try {
      await database
          .into(database.playlists)
          .insert(
            PlaylistsCompanion.insert(id: playlist.id, name: playlist.name),
          );
      return Ok(playlist);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(
          message: 'Could not create the playlist',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void>> renamePlaylist(String playlistId, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return Future.value(
        const Err(Failure.parse(message: 'A playlist needs a name')),
      );
    }
    return _run(
      'Could not rename the playlist',
      () =>
          (database.update(database.playlists)
                ..where((row) => row.id.equals(playlistId)))
              .write(PlaylistsCompanion(name: Value(trimmed))),
    );
  }

  @override
  Future<Result<void>> deletePlaylist(String playlistId) {
    // The favorites list is derived from track flags, never deleted.
    if (playlistId == Playlist.favoritesId) {
      return Future.value(
        const Err(Failure.unknown(message: 'Favorites cannot be deleted')),
      );
    }
    return _run('Could not delete the playlist', () async {
      await (database.delete(
        database.playlistTracks,
      )..where((row) => row.playlistId.equals(playlistId))).go();
      await (database.delete(
        database.playlists,
      )..where((row) => row.id.equals(playlistId))).go();
    });
  }

  @override
  Future<Result<void>> toggleFavorite(String trackId) {
    // Written through the generated update so drift notifies the streams
    // watching `tracks`; a raw customUpdate would leave the UI stale.
    return _run('Could not change the favorite', () async {
      final row = await (database.select(
        database.tracks,
      )..where((row) => row.id.equals(trackId))).getSingleOrNull();
      if (row == null) return;
      await (database.update(database.tracks)
            ..where((row) => row.id.equals(trackId)))
          .write(TracksCompanion(isFavorite: Value(!row.isFavorite)));
    });
  }

  @override
  Future<Result<void>> setMembership(
    String playlistId,
    String trackId, {
    required bool member,
  }) {
    if (playlistId == Playlist.favoritesId) {
      return Future.value(
        const Err(
          Failure.unknown(message: 'Use toggleFavorite for the favorites list'),
        ),
      );
    }
    if (!member) {
      return _run(
        'Could not remove the track from the playlist',
        () =>
            (database.delete(database.playlistTracks)..where(
                  (row) =>
                      row.playlistId.equals(playlistId) &
                      row.trackId.equals(trackId),
                ))
                .go(),
      );
    }
    return _run('Could not add the track to the playlist', () async {
      final maxPosition = database.playlistTracks.position.max();
      final next =
          await (database.selectOnly(database.playlistTracks)
                ..addColumns([maxPosition])
                ..where(database.playlistTracks.playlistId.equals(playlistId)))
              .map((row) => row.read(maxPosition))
              .getSingle();
      await database
          .into(database.playlistTracks)
          .insert(
            PlaylistTracksCompanion.insert(
              playlistId: playlistId,
              trackId: trackId,
              position: (next ?? -1) + 1,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  /// Emits the custom lists with their track count, ordered by name.
  Stream<List<Playlist>> _customPlaylistsStream() {
    final trackCount = database.playlistTracks.trackId.count();
    final query =
        database.select(database.playlists).join([
            leftOuterJoin(
              database.playlistTracks,
              database.playlistTracks.playlistId.equalsExp(
                database.playlists.id,
              ),
            ),
          ])
          ..addColumns([trackCount])
          ..groupBy([database.playlists.id])
          ..orderBy([
            OrderingTerm(
              expression: database.playlists.name.collate(Collate.noCase),
            ),
          ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          Playlist(
            id: row.readTable(database.playlists).id,
            name: row.readTable(database.playlists).name,
            trackCount: row.read(trackCount) ?? 0,
          ),
      ],
    );
  }

  /// Emits how many tracks are flagged as favorite.
  Stream<int> _favoriteCountStream() {
    final count = database.tracks.id.count();
    final query = database.selectOnly(database.tracks)
      ..addColumns([count])
      ..where(database.tracks.isFavorite.equals(true));
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  /// Runs [action] and maps a thrown exception to an IO failure.
  Future<Result<void>> _run(
    String message,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.io(message: message, cause: error, stackTrace: stackTrace),
      );
    }
  }

  Track _toTrack(TrackRow row) => Track(
    id: row.id,
    sourceId: row.sourceId,
    sourceItemId: row.sourceItemId,
    title: row.title,
    artist: row.artist,
    album: row.album,
    trackNumber: row.trackNumber,
    durationMs: row.durationMs,
    artworkRef: row.artworkRef == null ? null : ArtworkRef(row.artworkRef!),
    sampleRateHz: row.sampleRateHz,
    bitrateKbps: row.bitrateKbps,
    format: row.format,
    lyrics: row.lyrics,
    dateAdded: row.dateAdded,
    isFavorite: row.isFavorite,
  );
}
