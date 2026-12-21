import 'dart:math' as math;

import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/platform/artwork_file_exporter.dart';
import 'package:alloy/core/platform/audio_route_channel.dart';
import 'package:alloy/features/player/data/audio_handler.dart';
import 'package:alloy/features/player/data/audio_service_playback_engine.dart';
import 'package:alloy/features/player/domain/equalizer_gain.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Android playback: just_audio behind audio_service's media session.
final class AndroidPlaybackEngine extends AudioServicePlaybackEngine {
  /// Creates an engine around [handler] and the [equalizer] it owns.
  new({required super.handler, required this.equalizer, super.audioRoute});

  /// Equalizer attached to the player pipeline.
  final AndroidEqualizer equalizer;

  /// Starts the audio service and returns an engine driving it.
  static Future<AndroidPlaybackEngine> connect({
    required TrackUriResolver resolveUri,
    required ArtworkRepository artworkRepository,
    required ArtworkFileExporter artworkExporter,
    required AudioRouteChannel audioRoute,
    FavoriteControls? favoriteControls,
    RestoreQueue? restoreQueue,
  }) async {
    // One effect instance per player: just_audio refuses to share one.
    final equalizer = AndroidEqualizer();
    final handler = await AudioService.init(
      builder: () => AlloyAudioHandler(
        resolveUri: resolveUri,
        artworkRepository: artworkRepository,
        artworkExporter: artworkExporter,
        favoriteControls: favoriteControls,
        audioPipeline: AudioPipeline(androidAudioEffects: [equalizer]),
        restoreQueue: restoreQueue,
      ),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.dynamjobs.alloy.channel.audio',
        androidNotificationChannelName: 'Playback',
        // The launcher icon is an adaptive icon; Android renders its alpha as a
        // plain white dot. This monochrome drawable keeps the ring and dot
        // readable in the media notification.
        androidNotificationIcon: 'drawable/ic_stat_alloy',
        // Keep the service in the foreground while paused. Otherwise Android
        // 12+ may refuse to restart it when a media button arrives from the
        // background, and the system can kill it along with the session.
        androidStopForegroundOnPause: false,
      ),
    );
    return AndroidPlaybackEngine(
      handler: handler,
      equalizer: equalizer,
      audioRoute: audioRoute,
    );
  }

  /// Pushes the stored curve onto the device bands.
  ///
  /// The band layout belongs to the device (usually five bands), so the curve
  /// of the equalizer screen is sampled at each device band instead of being
  /// copied one to one.
  @override
  Future<void> applyStoredEqualizer() async {
    await equalizer.setEnabled(equalizerEnabled);
    // The layout is only known after the platform player has been activated.
    if (!equalizerEnabled || !platformActive) return;
    final parameters = await equalizer.parameters;
    final gains = equalizerGains;
    for (final band in parameters.bands) {
      final gain = _gainAt(gains, band.centerFrequency);
      await band.setGain(
        gain.clamp(parameters.minDecibels, parameters.maxDecibels),
      );
    }
  }

  /// Gain of [gains] at [frequencyHz], interpolated in log frequency.
  ///
  /// Equalizer bands are perceived by ratio, not by distance in hertz, so a
  /// linear interpolation over the logarithms follows the curve the user drew.
  static double _gainAt(List<EqualizerGain> gains, double frequencyHz) {
    if (gains.isEmpty) return 0;
    if (frequencyHz <= gains.first.frequencyHz) return gains.first.gainDb;
    if (frequencyHz >= gains.last.frequencyHz) return gains.last.gainDb;
    for (var i = 1; i < gains.length; i++) {
      final upper = gains[i];
      if (frequencyHz > upper.frequencyHz) continue;
      final lower = gains[i - 1];
      final span = math.log(upper.frequencyHz / lower.frequencyHz);
      final offset = math.log(frequencyHz / lower.frequencyHz);
      return lower.gainDb + (upper.gainDb - lower.gainDb) * (offset / span);
    }
    return gains.last.gainDb;
  }
}
