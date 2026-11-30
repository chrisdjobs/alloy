import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/features/library/presentation/playlist_screen.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:material_ui/material_ui.dart';

/// Favorites: the smart list built from the favorite flag of the tracks.
class FavoritesScreen extends StatelessWidget {
  /// Creates the favorites screen.
  const new({
    required this.onBack,
    required this.onPlay,
    required this.onShuffleAll,
    this.currentTrackId,
    this.isPlaying = false,
    super.key,
  });

  /// Returns to the previous screen.
  final VoidCallback onBack;

  /// Opens a track from the list.
  final PlayTracksCallback onPlay;

  /// Starts the favorites in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  /// Id of the track loaded in the player; its row marks itself.
  final String? currentTrackId;

  /// Whether the loaded track is playing.
  final bool isPlaying;

  /// Favorites are derived from the track flag, never stored as a row.
  static const _playlist = Playlist(
    id: Playlist.favoritesId,
    name: '',
    kind: PlaylistKind.favorites,
  );

  @override
  Widget build(BuildContext context) {
    return PlaylistScreen(
      playlist: _playlist,
      onBack: onBack,
      onPlay: onPlay,
      onShuffleAll: onShuffleAll,
      currentTrackId: currentTrackId,
      isPlaying: isPlaying,
    );
  }
}
