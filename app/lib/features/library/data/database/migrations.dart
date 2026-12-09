import 'package:drift/drift.dart';

/// Migration plan for the library database.
///
/// Version history:
/// - 1: tracks, artists and albums. `tracks.artwork_ref` is reserved from the
///   start (nullable content hash) so artwork only needed a version bump to be
///   populated, not a table reshape.
/// - 2: index on `tracks.artwork_ref`. Covers are resolved by hash, so all
///   tracks of one album share one cached image; scans fill the column
///   (existing libraries pick it up on the next rescan).
/// - 3: `tracks.lyrics`, the lyrics tag of the file. Stored so the player can
///   read them on demand instead of holding them in every `Track`; existing
///   libraries fill the column on the next rescan.
/// - 4: `play_history`, one row per counted play. Rows are written once a
///   track has been listened to for the play threshold, never on every
///   play/pause, so the Home statistics reflect real listening.
/// - 5: `skips`, one row per track left before the play threshold. Feeds the
///   Discover "Second go" filter, which needs to know when a track was
///   abandoned and that it was never played again.
/// - 6: `tracks.is_favorite` and the `playlists` / `playlist_tracks` tables.
///   Favorites are a flag on the track, so a rescan keeps them; custom lists
///   store membership and insertion order separately.
/// - 7: `lyrics_translations`, one row per track, target language and lyrics
///   hash. The hash makes a translation stale as soon as the source lyrics
///   change, so the same song is only sent to the translator once.
/// - 8: `tracks.file_size`, the size of the source item in bytes. Existing
///   libraries fill it on the next rescan.
/// - 9: `track_starts` and `track_completions`, one row per time a track
///   started sounding and per time it reached its end. They let the "not
///   listened to" screen tell passed tracks from unfinished ones; existing
///   libraries start empty, so tracks played before this version show as
///   unfinished.
/// - 10: the rest of the editable metadata (`album_artist`, `genre`, `year`,
///   `track_total`, `disc_number`) and `custom_artwork_ref`, a cover picked in
///   the editor that wins over the embedded one. Existing libraries fill the
///   tags on the next rescan; the custom cover survives it.
/// - 11: `tracks.is_hidden_from_library` and
///   `tracks.is_hidden_from_statistics`. Hidden tracks leave the library
///   browse and the statistics queries, but keep their row, playlists and
///   history so unhiding restores them.
/// - 12: `tracks.is_pinned`, the flag that keeps a track on top of the tracks
///   list. Like the other flags, a rescan keeps it.
///
/// Never edit an existing step: published database versions must replay
/// exactly. Add a new version and a new step instead.
MigrationStrategy buildMigrationStrategy() {
  return MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.database.customStatement(
          'CREATE INDEX tracks_artwork_ref_idx ON tracks (artwork_ref)',
        );
      }
      if (from < 3) {
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN lyrics TEXT',
        );
      }
      if (from < 4) {
        await migrator.database.customStatement(
          'CREATE TABLE play_history ( '
          'id TEXT NOT NULL PRIMARY KEY, '
          'track_id TEXT NOT NULL REFERENCES tracks (id), '
          'played_at INTEGER NOT NULL DEFAULT (unixepoch()))',
        );
        await migrator.database.customStatement(
          'CREATE INDEX play_history_track_id_idx ON play_history (track_id)',
        );
        await migrator.database.customStatement(
          'CREATE INDEX play_history_played_at_idx ON play_history (played_at)',
        );
      }
      if (from < 5) {
        await migrator.database.customStatement(
          'CREATE TABLE skips ( '
          'id TEXT NOT NULL PRIMARY KEY, '
          'track_id TEXT NOT NULL REFERENCES tracks (id), '
          'skipped_at INTEGER NOT NULL DEFAULT (unixepoch()))',
        );
        await migrator.database.customStatement(
          'CREATE INDEX skips_track_id_idx ON skips (track_id)',
        );
        await migrator.database.customStatement(
          'CREATE INDEX skips_skipped_at_idx ON skips (skipped_at)',
        );
      }
      if (from < 6) {
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN is_favorite '
          'INTEGER NOT NULL DEFAULT FALSE',
        );
        await migrator.database.customStatement(
          'CREATE TABLE playlists ( '
          'id TEXT NOT NULL PRIMARY KEY, '
          'name TEXT NOT NULL, '
          'created_at INTEGER NOT NULL DEFAULT (unixepoch()))',
        );
        await migrator.database.customStatement(
          'CREATE TABLE playlist_tracks ( '
          'playlist_id TEXT NOT NULL REFERENCES playlists (id), '
          'track_id TEXT NOT NULL REFERENCES tracks (id), '
          'position INTEGER NOT NULL, '
          'PRIMARY KEY (playlist_id, track_id))',
        );
        await migrator.database.customStatement(
          'CREATE INDEX playlist_tracks_track_id_idx '
          'ON playlist_tracks (track_id)',
        );
      }
      if (from < 7) {
        await migrator.database.customStatement(
          'CREATE TABLE lyrics_translations ( '
          'track_id TEXT NOT NULL REFERENCES tracks (id), '
          'language TEXT NOT NULL, '
          'lyrics_hash TEXT NOT NULL, '
          'translation TEXT NOT NULL, '
          'line_count INTEGER NOT NULL, '
          'updated_at INTEGER NOT NULL DEFAULT (unixepoch()), '
          'PRIMARY KEY (track_id, language, lyrics_hash))',
        );
      }
      if (from < 8) {
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN file_size INTEGER',
        );
      }
      if (from < 9) {
        await migrator.database.customStatement(
          'CREATE TABLE track_starts ( '
          'id TEXT NOT NULL PRIMARY KEY, '
          'track_id TEXT NOT NULL REFERENCES tracks (id), '
          'started_at INTEGER NOT NULL DEFAULT (unixepoch()))',
        );
        await migrator.database.customStatement(
          'CREATE INDEX track_starts_track_id_idx ON track_starts (track_id)',
        );
        await migrator.database.customStatement(
          'CREATE TABLE track_completions ( '
          'id TEXT NOT NULL PRIMARY KEY, '
          'track_id TEXT NOT NULL REFERENCES tracks (id), '
          'completed_at INTEGER NOT NULL DEFAULT (unixepoch()))',
        );
        await migrator.database.customStatement(
          'CREATE INDEX track_completions_track_id_idx '
          'ON track_completions (track_id)',
        );
      }
      if (from < 10) {
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN album_artist TEXT',
        );
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN genre TEXT',
        );
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN year INTEGER',
        );
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN track_total INTEGER',
        );
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN disc_number INTEGER',
        );
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN custom_artwork_ref TEXT',
        );
      }
      if (from < 11) {
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN is_hidden_from_library '
          'INTEGER NOT NULL DEFAULT FALSE',
        );
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN is_hidden_from_statistics '
          'INTEGER NOT NULL DEFAULT FALSE',
        );
      }
      if (from < 12) {
        await migrator.database.customStatement(
          'ALTER TABLE tracks ADD COLUMN is_pinned '
          'INTEGER NOT NULL DEFAULT FALSE',
        );
      }
    },
  );
}
