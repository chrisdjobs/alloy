import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/platform/artwork_file_exporter.dart';
import 'package:alloy/features/player/data/audio_handler.dart';
import 'package:alloy/features/player/data/audio_service_playback_engine.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:audio_service/audio_service.dart';

/// Android playback: just_audio behind audio_service's media session.
final class AndroidPlaybackEngine extends AudioServicePlaybackEngine {
  /// Creates an engine around [handler].
  new({required super.handler});

  /// Starts the audio service and returns an engine driving it.
  static Future<AndroidPlaybackEngine> connect({
    required TrackUriResolver resolveUri,
    required ArtworkRepository artworkRepository,
    required ArtworkFileExporter artworkExporter,
  }) async {
    final handler = await AudioService.init(
      builder: () => AlloyAudioHandler(
        resolveUri: resolveUri,
        artworkRepository: artworkRepository,
        artworkExporter: artworkExporter,
      ),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.dynamjobs.alloy.channel.audio',
        androidNotificationChannelName: 'Playback',
        androidNotificationOngoing: true,
      ),
    );
    return AndroidPlaybackEngine(handler: handler);
  }
}
