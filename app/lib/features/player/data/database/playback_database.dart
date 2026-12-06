import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'playback_database.g.dart';

/// Playback session database, separate from the library and settings ones.
@DriftDatabase(include: {'tables/playback_entries.drift'})
final class PlaybackDatabase extends _$PlaybackDatabase {
  /// Opens the playback session file.
  new() : super(_openConnection());

  /// Opens [e] instead of the app database; used by tests.
  new withExecutor(super.e);

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() =>
      driftDatabase(name: 'alloy_playback');
}
