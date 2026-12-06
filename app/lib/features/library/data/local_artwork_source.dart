import 'dart:typed_data';

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/track_cover_store.dart';
import 'package:alloy/core/platform/local_cover_reader.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:drift/drift.dart';

/// Supplies local cover bytes for an artwork reference.
///
/// The reference is a content hash, so any track carrying it can be used to
/// re-read the bytes: all tracks of an album share one cover. Covers picked by
/// the listener are resolved from their own store first.
final class LocalArtworkSource {
  /// Creates the source over the library [database] and [reader].
  new({required this.database, required this.reader, required this.coverStore});

  /// Library database that maps hashes back to files.
  final AppDatabase database;

  /// Reader that opens the tags or the folder image.
  final LocalCoverReader reader;

  /// Covers the listener picked in the track editor.
  final TrackCoverStore coverStore;

  /// Returns the cover behind [ref], or null when no track has it.
  Future<Uint8List?> coverBytes(ArtworkRef ref) async {
    final picked = await coverStore.read(ref);
    if (picked != null) return picked;

    final query = database.select(database.tracks)
      ..where((row) => row.artworkRef.equals(ref.hash))
      ..limit(1);
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return await reader.coverFor(row.sourceItemId);
  }
}
