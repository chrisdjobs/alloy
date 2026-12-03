import 'package:alloy/features/library/domain/track.dart';

/// Tracks that look like the same song.
class DuplicateGroup {
  /// Creates a group with the normalized [key] shared by [tracks].
  const new({required this.key, required this.tracks});

  /// Normalized artist and title that put the tracks together.
  final String key;

  /// Copies of the song, in the order they were found.
  final List<Track> tracks;
}

/// Groups [tracks] by normalized artist and title.
///
/// Only groups with at least two tracks are returned. The key keeps the artist
/// apart, so two albums with a track called "Intro" from different artists do
/// not count as duplicates.
List<DuplicateGroup> duplicateGroups(List<Track> tracks) {
  final grouped = <String, List<Track>>{};
  for (final track in tracks) {
    final title = _normalize(track.title);
    if (title.isEmpty) continue;
    final artist = _normalize(track.artist ?? '');
    (grouped['$artist|$title'] ??= []).add(track);
  }

  return [
    for (final entry in grouped.entries)
      if (entry.value.length > 1)
        DuplicateGroup(key: entry.key, tracks: entry.value),
  ]..sort((left, right) => left.key.compareTo(right.key));
}

/// Copies of every group after the first one, the space duplicates waste.
List<Track> duplicateExtras(List<DuplicateGroup> groups) {
  return [for (final group in groups) ...group.tracks.skip(1)];
}

/// Total size of [tracks] in bytes; tracks without a size count as zero.
int tracksSizeBytes(Iterable<Track> tracks) {
  var total = 0;
  for (final track in tracks) {
    total += track.fileSize ?? 0;
  }
  return total;
}

String _normalize(String value) {
  return value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}
