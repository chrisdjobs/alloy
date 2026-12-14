import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/audio_route_channel.dart';
import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reads the audio outputs the host reports.
///
/// Bootstrap installs the Android channel; every other host keeps the
/// unsupported default and lets the engine list its own outputs.
final audioRouteChannelProvider = Provider<AudioRouteChannel>(
  (ref) => const UnsupportedAudioRouteChannel(),
);

/// How the engine exposes where the sound comes out.
final audioOutputModeProvider = Provider<AudioOutputMode>((ref) {
  return ref.watch(playbackEngineProvider).audioOutputMode;
});

/// Outputs the engine reports right now.
///
/// A backend that cannot list them answers empty, which the dialog shows as
/// "no outputs" instead of an error: the system still plays the sound.
final FutureProvider<List<AudioOutput>> audioOutputsProvider =
    FutureProvider.autoDispose<List<AudioOutput>>((ref) async {
      final engine = ref.watch(playbackEngineProvider);
      final result = await engine.audioOutputs();
      final failure = result.failureOrNull;
      if (failure == null) {
        return result.valueOrNull ?? const <AudioOutput>[];
      }
      Logger.error(
        failure.message ?? 'Could not list the audio outputs',
        error: failure.cause,
        stackTrace: failure.stackTrace,
      );
      return const <AudioOutput>[];
    });

/// Label of [output]: the host name when it has one, else its kind.
String audioOutputLabel(AppLocalizations l10n, AudioOutput output) {
  if (output.name.isNotEmpty) return output.name;
  return switch (output.kind) {
    AudioOutputKind.automatic => l10n.audioOutputAutomatic,
    AudioOutputKind.speaker => l10n.audioOutputThisDevice,
    AudioOutputKind.headphones => l10n.audioOutputHeadphones,
    AudioOutputKind.bluetooth => l10n.audioOutputBluetooth,
    AudioOutputKind.usb => l10n.audioOutputUsb,
    AudioOutputKind.other => l10n.audioOutputOther,
  };
}
