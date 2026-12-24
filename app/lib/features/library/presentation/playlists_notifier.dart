import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/features/playlists/domain/playlist_repository.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'playlists_notifier.g.dart';

/// Repository behind the playlist surfaces; bootstrap overrides it.
final playlistsRepositoryProvider = Provider<PlaylistRepository>((ref) {
  throw UnimplementedError(
    'playlistsRepositoryProvider must be overridden during bootstrap',
  );
});

/// Exposes the playlists and the changes the UI can make to them.
@Riverpod(keepAlive: true)
class PlaylistsNotifier extends _$PlaylistsNotifier {
  @override
  Stream<List<Playlist>> build() {
    return ref.watch(playlistsRepositoryProvider).playlistsStream();
  }

  /// Creates a custom playlist named [name].
  Future<Result<Playlist>> create(String name) {
    return ref.read(playlistsRepositoryProvider).createPlaylist(name);
  }

  /// Renames the custom playlist [playlistId].
  Future<Result<void>> rename(String playlistId, String name) {
    return ref
        .read(playlistsRepositoryProvider)
        .renamePlaylist(playlistId, name);
  }

  /// Deletes the custom playlist [playlistId].
  Future<Result<void>> delete(String playlistId) {
    return ref.read(playlistsRepositoryProvider).deletePlaylist(playlistId);
  }

  /// Adds [trackId] to [playlistId], or removes it when [member] is false.
  Future<Result<void>> setMembership(
    String playlistId,
    String trackId, {
    required bool member,
  }) {
    return ref
        .read(playlistsRepositoryProvider)
        .setMembership(playlistId, trackId, member: member);
  }

  /// Flips the favorite flag of [trackId].
  Future<Result<void>> toggleFavorite(String trackId) {
    return ref.read(playlistsRepositoryProvider).toggleFavorite(trackId);
  }

  /// Creates a playlist named [name] and adds [trackId] to it.
  Future<Result<Playlist>> createWithTrack(String name, String trackId) {
    return createWithTracks(name, [trackId]);
  }

  /// Creates a playlist named [name] and adds every id of [trackIds] to it.
  Future<Result<Playlist>> createWithTracks(
    String name,
    Iterable<String> trackIds,
  ) async {
    final repository = ref.read(playlistsRepositoryProvider);
    final created = await repository.createPlaylist(name);
    final creationFailure = created.failureOrNull;
    if (creationFailure != null) return created;

    final playlist = created.valueOrNull!;
    for (final trackId in trackIds) {
      final membership = await repository.setMembership(
        playlist.id,
        trackId,
        member: true,
      );
      final failure = membership.failureOrNull;
      if (failure != null) return Err<Playlist>(failure);
    }
    return Ok(playlist);
  }
}

/// Playlists of the library in the order chosen for the playlists tab.
@Riverpod(keepAlive: true)
List<Playlist> sortedPlaylists(Ref ref) {
  final sort = ref.watch(
    libraryViewOptionsProvider.select((options) => options.playlistsSort),
  );
  final playlists = ref.watch(playlistsProvider).value ?? const <Playlist>[];
  return sortPlaylists(playlists, sort);
}

/// Emits the ids of the custom lists that contain [trackId].
@Riverpod(keepAlive: true)
Stream<Set<String>> playlistMemberships(Ref ref, String trackId) {
  return ref.watch(playlistsRepositoryProvider).membershipsStream(trackId);
}

/// Emits the ids of the tracks flagged as favorite.
@Riverpod(keepAlive: true)
Stream<Set<String>> favoriteTrackIds(Ref ref) {
  return ref.watch(playlistsRepositoryProvider).favoriteTrackIdsStream();
}

/// Emits the tracks of [playlistId] in the order the list stores them.
@Riverpod(keepAlive: true)
Stream<List<Track>> playlistTracks(Ref ref, String playlistId) {
  return ref.watch(playlistsRepositoryProvider).tracksStream(playlistId);
}

/// Playlist another surface asked the library to open.
///
/// The library consumes it once and clears it, so requesting the same list
/// twice in a row opens it again.
@Riverpod(keepAlive: true)
class PlaylistOpenRequest extends _$PlaylistOpenRequest {
  @override
  Playlist? build() => null;

  /// Playlist the library should show; null once the request was handled.
  void request(Playlist? playlist) {
    if (state == playlist) return;
    state = playlist;
  }
}
