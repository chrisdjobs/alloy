import 'dart:async';

import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/home_widget_bridge.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/settings/domain/accent_resolution.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Platform bridge to the Android home-screen widget.
///
/// Bootstrap overrides it on Android; other hosts and tests keep the no-op
/// fallback.
final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>(
  (ref) => const UnsupportedHomeWidgetBridge(),
);

/// Keeps the Android home-screen widget in step with playback and appearance.
///
/// The widget is a native surface: this provider mirrors the playback snapshot,
/// the resolved appearance and the current track's cover out, and forwards the
/// widget's transport buttons to the player. Position changes only reach the
/// widget once per elapsed second, and only while the time readout is on.
final homeWidgetBridgeSyncProvider = Provider<void>((ref) {
  final bridge = ref.watch(homeWidgetBridgeProvider);
  _registerActionHandler(bridge, ref);
  ref.onDispose(() => _clearActionHandler(bridge));

  var disposed = false;
  ref.onDispose(() => disposed = true);

  ({
    String title,
    String artist,
    bool playing,
    int? durationMs,
    int second,
    bool timeEnabled,
  })?
  lastPlayback;

  void pushPlayback(HomeWidgetBridge target) {
    final state = ref.read(playerProvider).value;
    if (state == null) return;
    final settings = ref.read(settingsProvider);
    final durationMs =
        state.duration?.inMilliseconds ?? state.track?.durationMs;
    final positionMs = state.position.inMilliseconds;
    final snapshot = (
      title: state.track?.title ?? '',
      artist: state.track?.artist ?? '',
      playing: state.playing,
      durationMs: durationMs,
      second: settings.widgetTimeEnabled ? state.position.inSeconds : 0,
      timeEnabled: settings.widgetTimeEnabled,
    );
    if (snapshot == lastPlayback) return;
    lastPlayback = snapshot;
    unawaited(
      target.updatePlayback(
        title: snapshot.title,
        artist: snapshot.artist,
        playing: snapshot.playing,
        positionMs: positionMs,
        durationMs: snapshot.durationMs,
      ),
    );
  }

  ({
    String shape,
    String background,
    String playButton,
    int accentArgb,
    bool coverEnabled,
    bool previousNextEnabled,
    bool timeEnabled,
  })?
  lastAppearance;

  var coverAccentArgb = 0;

  void pushAppearance(HomeWidgetBridge target) {
    final settings = ref.read(settingsProvider);
    final preset = ref.read(activeGradientPresetProvider);
    final accentArgb = resolveAccentArgb(
      source: settings.accentSource,
      presetAccent: preset.accent.toARGB32(),
      defaultAccent: AppColors.accent.toARGB32(),
      accentArgb: settings.accentArgb,
      coverAccent: coverAccentArgb == 0 ? null : coverAccentArgb,
    );
    final snapshot = (
      shape: settings.widgetShape.name,
      background: settings.widgetBackground.name,
      playButton: settings.widgetPlayButton.name,
      accentArgb: accentArgb,
      coverEnabled: settings.widgetCoverEnabled,
      previousNextEnabled: settings.widgetPreviousNextEnabled,
      timeEnabled: settings.widgetTimeEnabled,
    );
    if (snapshot == lastAppearance) return;
    lastAppearance = snapshot;
    unawaited(
      target.updateAppearance(
        shape: snapshot.shape,
        background: snapshot.background,
        playButton: snapshot.playButton,
        accentArgb: snapshot.accentArgb,
        coverEnabled: snapshot.coverEnabled,
        previousNextEnabled: snapshot.previousNextEnabled,
        timeEnabled: snapshot.timeEnabled,
      ),
    );
  }

  var coverPushed = false;
  ArtworkRef? lastArtwork;

  Future<void> pushCover(
    HomeWidgetBridge target,
    ArtworkRef? artworkRef,
  ) async {
    if (coverPushed && artworkRef == lastArtwork) return;
    coverPushed = true;
    lastArtwork = artworkRef;
    if (artworkRef == null) {
      coverAccentArgb = 0;
      await target.updateCover(
        cover: null,
        backdrop: null,
        backdropColorArgb: null,
      );
      pushAppearance(target);
      return;
    }
    final ArtworkVisual? visual;
    try {
      visual = await ref
          .read(artworkRepositoryProvider)
          .visualFor(artworkRef, ArtworkSize.large);
    } on Object catch (error) {
      Logger.warning('Could not mirror artwork to the widget: $error');
      return;
    }
    if (disposed) return;
    // Drop the result if the track changed while the cover was loading.
    if (ref.read(playerProvider).value?.track?.artworkRef != artworkRef) {
      return;
    }
    coverAccentArgb = visual?.accentColorArgb ?? 0;
    await target.updateCover(
      cover: visual?.cover,
      backdrop: visual?.backdrop,
      backdropColorArgb: visual?.backdropColorArgb,
    );
    // The accent may follow the cover, so the appearance is pushed again once
    // the cover accent is known; the snapshot check skips it when unchanged.
    pushAppearance(target);
  }

  ref
    ..listen(playerProvider, (_, next) {
      final state = next.value;
      if (state == null) return;
      pushPlayback(bridge);
      unawaited(pushCover(bridge, state.track?.artworkRef));
    }, fireImmediately: true)
    ..listen(settingsProvider, (_, _) {
      pushAppearance(bridge);
      // The time switch and the track length both affect the playback
      // snapshot; re-checking here keeps them from waiting for a state event.
      pushPlayback(bridge);
    }, fireImmediately: true);
});

/// Forwards the widget's transport buttons to the player.
void _registerActionHandler(HomeWidgetBridge bridge, Ref ref) {
  bridge.setActionHandler((action) {
    final player = ref.read(playerProvider.notifier);
    return switch (action) {
      HomeWidgetAction.togglePlayPause => player.togglePlayPause(),
      HomeWidgetAction.next => player.next(),
      HomeWidgetAction.previous => player.previous(),
    };
  });
}

/// Stops forwarding widget controls when the sync provider is disposed.
void _clearActionHandler(HomeWidgetBridge bridge) {
  bridge.setActionHandler(null);
}
