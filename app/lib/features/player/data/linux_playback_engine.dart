import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/failure.dart';
import 'package:alloy/core/platform/artwork_file_exporter.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/player/data/audio_handler.dart';
import 'package:alloy/features/player/data/audio_service_playback_engine.dart';
import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/domain/equalizer_gain.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:media_kit/media_kit.dart';

/// Linux playback: just_audio through media_kit, exposed over MPRIS.
///
/// Known limitation: `audio_service_mpris` 0.2.1 has no seek or volume
/// support, so desktop media keys can play, pause and skip but not seek.
final class LinuxPlaybackEngine extends AudioServicePlaybackEngine {
  /// Creates an engine around [handler].
  new({required super.handler});

  /// media_kit shuffles its own playlist and ignores the order just_audio
  /// sends, so the queue sheet cannot follow the order that plays on Linux.
  @override
  bool get supportsShuffleOrder => false;

  /// mpv lists its outputs and moves the sound between them.
  @override
  AudioOutputMode get audioOutputMode => AudioOutputMode.selectable;

  /// Lists the outputs mpv knows about and marks the one in use.
  @override
  Future<Result<List<AudioOutput>>> audioOutputs() async {
    final platform = _nativePlayer;
    if (platform == null) return const Ok<List<AudioOutput>>([]);
    try {
      await platform.waitForPlayerInitialization;
      final devices = platform.state.audioDevices;
      // mpv reports the resolved device; when it is not in the list (or the
      // list is not there yet) the automatic entry is the one in use.
      final current = platform.state.audioDevice.name;
      final listed = devices.any((device) => device.name == current);
      return Ok([
        for (final device in devices)
          AudioOutput(
            id: device.name,
            name: device.description,
            kind: device.name == _automaticDevice
                ? AudioOutputKind.automatic
                : AudioOutputKind.other,
            current: listed
                ? device.name == current
                : device.name == _automaticDevice,
          ),
      ]);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.unknown(
          message: 'Could not list the audio outputs',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Moves the sound to the mpv output with [outputId].
  @override
  Future<Result<void>> setAudioOutput(String outputId) async {
    final platform = _nativePlayer;
    if (platform == null) {
      return const Err(
        Failure.unknown(message: 'The audio player is not ready'),
      );
    }
    try {
      // A device listed since the dialog opened comes back as a plain name;
      // mpv resolves it the same way.
      final device = platform.state.audioDevices.firstWhere(
        (device) => device.name == outputId,
        orElse: () => AudioDevice(outputId, ''),
      );
      await platform.setAudioDevice(device);
      return const Ok<void>(null);
    } on Exception catch (error, stackTrace) {
      return Err(
        Failure.unknown(
          message: 'Could not switch the audio output',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// mpv's own entry that follows the system default.
  static const _automaticDevice = 'auto';

  /// mpv instance behind the just_audio player, when it exists.
  NativePlayer? get _nativePlayer {
    final player = JustAudioMediaKit.activePlayer?.player;
    final platform = player?.platform;
    return platform is NativePlayer ? platform : null;
  }

  /// Starts the audio service and returns an engine driving it.
  ///
  /// The generated plugin registrant already installed the MPRIS platform
  /// interface, so this only needs to start the service.
  static Future<LinuxPlaybackEngine> connect({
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
        androidNotificationChannelName: 'Alloy',
      ),
    );
    return LinuxPlaybackEngine(handler: handler);
  }

  /// Writes the stored curve into mpv's audio filter chain.
  ///
  /// media_kit has no equalizer of its own, but it exposes the libmpv instance,
  /// and mpv runs FFmpeg's peaking equalizer through its `lavfi` wrapper: one
  /// filter per band, each lifting or cutting its centre frequency.
  @override
  Future<void> applyStoredEqualizer() async {
    // With pitch shift enabled, media_kit keeps speed and pitch in the same
    // mpv `af` chain the equalizer writes, so applying the curve would drop
    // the values the user picked. The settings accept that tradeoff: speed
    // and pitch win on Linux, and the curve returns at normal rate.
    if (playbackSpeed != PlaybackRate.normal ||
        playbackPitch != PlaybackRate.normal) {
      return;
    }
    final player = JustAudioMediaKit.activePlayer?.player;
    final platform = player?.platform;
    if (platform is! NativePlayer) return;
    await platform.setProperty('af', _filterChain());
  }

  /// mpv filter chain for the current curve; empty bypasses the equalizer.
  String _filterChain() {
    final gains = equalizerGains;
    if (!equalizerEnabled || gains.isEmpty) return '';
    final filters = <String>[
      for (final gain in gains)
        if (gain.gainDb != 0) _bandFilter(gain),
    ];
    // A flat curve would only burn CPU, so it leaves the chain empty too.
    if (filters.isEmpty) return '';
    return 'lavfi=[${filters.join(',')}]';
  }

  /// One FFmpeg peaking filter around the centre frequency of [gain].
  static String _bandFilter(EqualizerGain gain) {
    final frequency = gain.frequencyHz.round();
    final decibels = gain.gainDb.toStringAsFixed(1);
    return 'equalizer=f=$frequency:width_type=q:width=1:g=$decibels';
  }
}
