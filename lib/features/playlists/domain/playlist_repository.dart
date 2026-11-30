import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';

/// Custom playlists and the favorite flag of every track.
///
/// The favorites list is not stored: it is derived from the tracks flagged as
/// favorite, so it is always in sync with the library.
abstract interface class PlaylistRepository {
  /// Emits the favorites list first (only while it has tracks) and then the
  /// custom lists, ordered by name.
  Stream<List<Playlist>> playlistsStream();

  /// Emits the tracks of [playlistId].
  ///
  /// Passing [Playlist.favoritesId] resolves to the favorited tracks.
  Stream<List<Track>> tracksStream(String playlistId);

  /// Emits the ids of the favorited tracks.
  Stream<Set<String>> favoriteTrackIdsStream();

  /// Emits the ids of the custom lists that contain [trackId].
  Stream<Set<String>> membershipsStream(String trackId);

  /// Creates a custom playlist named [name] and returns it.
  Future<Result<Playlist>> createPlaylist(String name);

  /// Renames the custom playlist [playlistId].
  Future<Result<void>> renamePlaylist(String playlistId, String name);

  /// Deletes the custom playlist [playlistId]; its tracks stay in the library.
  Future<Result<void>> deletePlaylist(String playlistId);

  /// Flips the favorite flag of [trackId].
  Future<Result<void>> toggleFavorite(String trackId);

  /// Adds [trackId] to [playlistId], or removes it when [member] is false.
  Future<Result<void>> setMembership(
    String playlistId,
    String trackId, {
    required bool member,
  });
}
