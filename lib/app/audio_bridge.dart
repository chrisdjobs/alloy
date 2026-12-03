import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the playback engine in sync with the speed and pitch settings.
///
/// The screens only persist what the user picked; this provider is the single
/// place that turns those settings into engine calls, so the settings feature
/// does not import the player's presentation layer.
final audioBridgeProvider = Provider<void>((ref) {
  // Settings change for many reasons (accent color, language, start tab), and
  // pushing the rate on each of them would hit the platform player for
  // nothing. Only a different speed or pitch reaches the engine.
  ({double speed, double pitch})? applied;
  // A slider drag moves the value on every frame; the platform player gets
  // the first value of a burst at once and then at most one per window (on
  // Linux every rate change rewrites mpv's audio filter chain).
  AppSettings? queued;
  Timer? window;

  bool unchanged(AppSettings settings) {
    final last = applied;
    return last != null &&
        last.speed == settings.playbackSpeed &&
        last.pitch == settings.pitch;
  }

  Future<void> apply(AppSettings settings) async {
    if (unchanged(settings)) return;
    applied = (speed: settings.playbackSpeed, pitch: settings.pitch);
    final engine = ref.read(playbackEngineProvider);
    final speedFailure = (await engine.setSpeed(settings.playbackSpeed))
        .failureOrNull;
    if (speedFailure != null) {
      Logger.error(
        speedFailure.message ?? 'Could not apply the playback speed',
        error: speedFailure.cause,
        stackTrace: speedFailure.stackTrace,
      );
    }
    final pitchFailure = (await engine.setPitch(settings.pitch)).failureOrNull;
    if (pitchFailure != null) {
      Logger.error(
        pitchFailure.message ?? 'Could not apply the pitch',
        error: pitchFailure.cause,
        stackTrace: pitchFailure.stackTrace,
      );
    }
  }

  Future<void> flush() async {
    final settings = queued;
    queued = null;
    if (settings != null) await apply(settings);
  }

  void schedule(AppSettings settings) {
    queued = settings;
    if (window != null) return;
    unawaited(flush());
    window = Timer(_applyWindow, () {
      window = null;
      unawaited(flush());
    });
  }

  ref
    ..onDispose(() => window?.cancel())
    ..listen(
      settingsProvider,
      (_, next) => schedule(next),
      fireImmediately: true,
    )
    ..listen(playbackEngineHolderProvider, (_, _) {
      // A replacement engine starts at normal speed and pitch; pushing the
      // current settings again keeps the sound constant across the swap.
      applied = null;
      schedule(ref.read(settingsProvider));
    });
});

/// Shortest gap between two speed or pitch changes reaching the engine.
const _applyWindow = Duration(milliseconds: 80);
