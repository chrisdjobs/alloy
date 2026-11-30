import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/features/playlists/domain/playlist_repository.dart';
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
}

/// Emits the tracks of [playlistId] in the order the list stores them.
@Riverpod(keepAlive: true)
Stream<List<Track>> playlistTracks(Ref ref, String playlistId) {
  return ref.watch(playlistsRepositoryProvider).tracksStream(playlistId);
}
