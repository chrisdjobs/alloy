import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'track.freezed.dart';

/// A playable track, independent of the source it comes from.
///
/// Local files and remote sources share this model; [sourceItemId] is whatever
/// the owning `MusicSource` uses to address the item.
@freezed
abstract class Track with _$Track {
  /// Creates a track.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory Track({
    required String id,
    required String sourceId,
    required String sourceItemId,
    required String title,
    String? artist,
    String? album,
    String? albumArtist,
    String? genre,
    int? year,
    int? trackNumber,
    int? trackTotal,
    int? discNumber,
    int? durationMs,
    ArtworkRef? artworkRef,
    int? sampleRateHz,
    int? bitrateKbps,
    String? format,

    /// Size of the source item in bytes, when the source reports one.
    int? fileSize,

    /// Lyrics embedded in the file tags, read on demand by the player.
    String? lyrics,

    /// When the source added the track; drives the Home "recently added" list.
    DateTime? dateAdded,

    /// Whether the listener marked the track as favorite.
    @Default(false) bool isFavorite,

    /// Whether the listener hid the track from the library browse.
    @Default(false) bool isHiddenFromLibrary,

    /// Whether the listener hid the track from the statistics.
    @Default(false) bool isHiddenFromStatistics,

    /// Whether the listener pinned the track on top of the tracks list.
    @Default(false) bool isPinned,
  }) = _Track;
}

/// Convenience values derived from [Track] metadata.
extension TrackMetadata on Track {
  /// Track length, when the source reported one.
  Duration? get duration =>
      durationMs == null ? null : Duration(milliseconds: durationMs!);
}
