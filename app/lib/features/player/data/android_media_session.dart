import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/platform/artwork_file_exporter.dart';
import 'package:alloy/core/platform/audio_route_channel.dart';
import 'package:alloy/features/player/data/android_playback_engine.dart';
import 'package:alloy/features/player/data/audio_handler.dart';
import 'package:alloy/features/player/domain/media_session.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';

/// Starts the Android media session behind the playback notification.
final class AndroidMediaSession implements MediaSession {
  /// Creates the starter around the library and artwork dependencies.
  ///
  /// [favoriteControls] replaces the notification's stop button with a
  /// favorite toggle. [restoreQueue] loads the saved session when a media
  /// button reaches a handler rebuilt after process death.
  new({
    required this.resolveUri,
    required this.artworkRepository,
    required this.artworkExporter,
    required this.audioRoute,
    this.favoriteControls,
    this.restoreQueue,
  });

  /// Turns a track into the URI the player opens.
  final TrackUriResolver resolveUri;

  /// Resolves the cover the media notification shows.
  final ArtworkRepository artworkRepository;

  /// Writes covers to a file the system media session can read.
  final ArtworkFileExporter artworkExporter;

  /// Reads the audio outputs the system reports.
  final AudioRouteChannel audioRoute;

  /// Favorite wiring of the notification, when the library supports it.
  final FavoriteControls? favoriteControls;

  /// Loads the saved queue when a media button reaches an empty handler.
  final RestoreQueue? restoreQueue;

  /// Whether the session was started in this app run.
  ///
  /// `AudioService.init` must run once: a second call would fight the running
  /// foreground service, so later starts report that there is nothing to do.
  var _started = false;

  @override
  Future<PlaybackEngine?> start() async {
    if (_started) return null;
    final engine = await AndroidPlaybackEngine.connect(
      resolveUri: resolveUri,
      artworkRepository: artworkRepository,
      artworkExporter: artworkExporter,
      audioRoute: audioRoute,
      favoriteControls: favoriteControls,
      restoreQueue: restoreQueue,
    );
    _started = true;
    return engine;
  }
}
