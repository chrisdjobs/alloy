import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'playlist.freezed.dart';

/// Where a playlist comes from.
enum PlaylistKind {
  /// List created and named by the listener.
  custom,

  /// Built-in smart list holding every favorited track.
  favorites,
}

/// A named list of tracks.
///
/// The favorites list is derived from the tracks flagged as favorite, so its
/// [name] is empty and the UI localizes it from [kind].
@freezed
abstract class Playlist with _$Playlist {
  /// Creates a playlist.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory Playlist({
    required String id,
    required String name,
    @Default(PlaylistKind.custom) PlaylistKind kind,
    @Default(0) int trackCount,

    /// When the listener created the custom list; the favorites list has no
    /// creation date.
    DateTime? createdAt,
    ArtworkRef? artworkRef,
  }) = _Playlist;

  /// Identifier of the built-in favorites list.
  static const String favoritesId = 'favorites';
}
