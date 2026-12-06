import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/features/player/domain/equalizer_gain.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/domain/equalizer.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps the playback engine in sync with the equalizer settings.
///
/// The screens only persist what the user picked; this provider is the single
/// place that turns those settings into the hertz/decibel curve the engine
/// understands, so neither feature has to know about the other's layers.
final equalizerBridgeProvider = Provider<void>((ref) {
  // Settings change for many reasons (accent color, language, start tab), and
  // pushing the curve on each of them would hit the platform player for
  // nothing. Only a different switch or curve reaches the engine.
  ({bool enabled, List<double> gains})? applied;
  // A band drag moves the curve on every frame; the platform player gets the
  // first curve of a burst at once and then at most one per window (mpv
  // rebuilds its filter chain, Android does six RPCs per apply).
  AppSettings? queued;
  Timer? window;

  bool unchanged(AppSettings settings) {
    final last = applied;
    if (last == null) return false;
    if (last.enabled != settings.equalizerEnabled) return false;
    final gains = settings.equalizerGainsDb;
    if (last.gains.length != gains.length) return false;
    for (var i = 0; i < gains.length; i++) {
      if (last.gains[i] != gains[i]) return false;
    }
    return true;
  }

  Future<void> apply(AppSettings settings) async {
    if (unchanged(settings)) return;
    applied = (
      enabled: settings.equalizerEnabled,
      gains: List.unmodifiable(settings.equalizerGainsDb),
    );
    final failure =
        (await ref
                .read(playbackEngineProvider)
                .applyEqualizer(
                  enabled: settings.equalizerEnabled,
                  gains: equalizerCurve(settings.equalizerGainsDb),
                ))
            .failureOrNull;
    if (failure == null) return;
    Logger.error(
      failure.message ?? 'Could not apply the equalizer',
      error: failure.cause,
      stackTrace: failure.stackTrace,
    );
  }

  void flush() {
    final settings = queued;
    queued = null;
    if (settings != null) unawaited(apply(settings));
  }

  void schedule(AppSettings settings) {
    queued = settings;
    if (window != null) return;
    flush();
    window = Timer(_applyWindow, () {
      window = null;
      flush();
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
      // A replacement engine starts with the equalizer off; pushing the current
      // curve again keeps the sound constant across the swap.
      applied = null;
      schedule(ref.read(settingsProvider));
    });
});

/// Shortest gap between two equalizer changes reaching the engine.
const _applyWindow = Duration(milliseconds: 80);

/// Curve the engine applies for [gainsDb], one gain per band frequency.
///
/// A stored curve with a different length is dropped band by band, so a value
/// from another version never reaches the engine with the wrong frequency.
List<EqualizerGain> equalizerCurve(List<double> gainsDb) {
  const bands = EqualizerBands.frequencies;
  final length = gainsDb.length < bands.length ? gainsDb.length : bands.length;
  return [
    for (var i = 0; i < length; i++)
      EqualizerGain(frequencyHz: bands[i], gainDb: gainsDb[i]),
  ];
}
