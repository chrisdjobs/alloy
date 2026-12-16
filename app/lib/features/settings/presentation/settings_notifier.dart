import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/app_icon_switcher.dart';
import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/domain/equalizer.dart';
import 'package:alloy/features/settings/domain/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_notifier.g.dart';

/// Repository behind the visual settings.
///
/// Hosts override it with a persisted one during bootstrap; the in-memory
/// fallback keeps widgets and tests working without storage.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return InMemorySettingsRepository();
});

/// Switches the launcher icon.
///
/// Bootstrap overrides it on Android and Linux; the no-op fallback keeps other
/// hosts and tests working.
final appIconSwitcherProvider = Provider<AppIconSwitcher>((ref) {
  return const NoopAppIconSwitcher();
});

/// Exposes [AppSettings] and persists every change.
@Riverpod(keepAlive: true)
class SettingsNotifier extends _$SettingsNotifier {
  @override
  AppSettings build() {
    final repository = ref.watch(settingsRepositoryProvider);
    final subscription = repository.changes.listen((settings) {
      state = settings;
    });
    ref.onDispose(() => unawaited(subscription.cancel()));
    return repository.current;
  }

  /// Persists [settings]; a failure is logged and leaves the state untouched.
  Future<void> replace(AppSettings settings) async {
    final failure = (await ref.read(settingsRepositoryProvider).save(settings))
        .failureOrNull;
    if (failure == null) return;
    Logger.error(
      failure.message ?? 'Could not save the settings',
      error: failure.cause,
      stackTrace: failure.stackTrace,
    );
  }

  /// Selects the destination the app opens on next launch.
  Future<void> setStartTab(AppTab tab) {
    return replace(state.copyWith(startTab: tab));
  }

  /// Stores the bottom bar order.
  Future<void> setNavOrder(List<AppTab> order) {
    return replace(state.copyWith(navOrder: order));
  }

  /// Selects the library section the app opens on.
  Future<void> setLibraryStartTab(LibraryStartTab tab) {
    return replace(state.copyWith(libraryStartTab: tab));
  }

  /// Switches between the icon packs.
  Future<void> setIconPack(AppIconPack pack) {
    return replace(state.copyWith(iconPack: pack));
  }

  /// Whether the accent follows the phone's Material You colors.
  Future<void> setSystemColorsEnabled(bool enabled) {
    return replace(state.copyWith(systemColorsEnabled: enabled));
  }

  /// Whether the bottom bar shows a search button.
  Future<void> setSearchInBarEnabled(bool enabled) {
    return replace(state.copyWith(searchInBarEnabled: enabled));
  }

  /// Picks the colors of the active tab pill.
  Future<void> setActiveTabPillStyle(AppTabPillStyle style) {
    return replace(state.copyWith(activeTabPillStyle: style));
  }

  /// Sets the accent color; null restores the design default.
  ///
  /// Picking a color also turns off [AppSettings.accentFromIcon].
  Future<void> setAccent(int? argb) {
    return replace(state.copyWith(accentArgb: argb, accentFromIcon: false));
  }

  /// Whether the accent follows the dominant color of the app icon.
  Future<void> setAccentFromIcon(bool enabled) {
    return replace(state.copyWith(accentFromIcon: enabled));
  }

  /// Stores the folders the device scan skips.
  Future<void> setExcludedFolders(List<String> folders) {
    return replace(state.copyWith(excludedFolders: folders));
  }

  /// Selects the launcher icon preset and applies it to the host.
  Future<void> setAppIcon(String id) async {
    await replace(state.copyWith(appIconId: id));
    final applied = await ref.read(appIconSwitcherProvider).setIcon(id);
    if (!applied) {
      Logger.warning('The host could not apply the app icon $id');
    }
  }

  /// Sets the language override; null follows the system locale.
  Future<void> setLocale(String? code) {
    return replace(state.copyWith(localeCode: code));
  }

  /// Whether Discover starts previewing as soon as it opens.
  Future<void> setDiscoverPlayOnOpening(bool enabled) {
    return replace(state.copyWith(discoverPlayOnOpening: enabled));
  }

  /// Whether leaving Discover restores the queue that was playing before.
  Future<void> setDiscoverBackToMusicOnLeaving(bool enabled) {
    return replace(state.copyWith(discoverBackToMusicOnLeaving: enabled));
  }

  /// Whether the equalizer shapes the output.
  Future<void> setEqualizerEnabled(bool enabled) {
    return replace(state.copyWith(equalizerEnabled: enabled));
  }

  /// Selects the equalizer preset and stores the curve it applies.
  Future<void> setEqualizerPreset(EqualizerPreset preset) {
    return replace(
      state.copyWith(
        equalizerPreset: preset,
        equalizerGainsDb: preset.gainsDb(current: state.equalizerGainsDb),
      ),
    );
  }

  /// Moves the gain of the band at [index]; the curve becomes custom.
  ///
  /// The curve only moves in memory, so a drag follows the finger without one
  /// full settings write per frame; [persistEqualizer] stores it once the band
  /// is released.
  void previewEqualizerGain(int index, double gainDb) {
    if (index < 0 || index >= state.equalizerGainsDb.length) return;
    final gains = List<double>.of(state.equalizerGainsDb);
    gains[index] = EqualizerBands.clampGain(gainDb);
    state = state.copyWith(
      equalizerPreset: EqualizerPreset.custom,
      equalizerGainsDb: gains,
    );
  }

  /// Stores the equalizer curve as it stands.
  Future<void> persistEqualizer() => replace(state);

  /// Flattens every band and selects the flat preset.
  Future<void> resetEqualizer() {
    return replace(
      state.copyWith(
        equalizerPreset: EqualizerPreset.flat,
        equalizerGainsDb: EqualizerBands.flatGains,
      ),
    );
  }

  /// Sets the playback speed.
  ///
  /// The value is clamped to the range the engine accepts before it is stored.
  Future<void> setPlaybackSpeed(double speed) {
    return replace(state.copyWith(playbackSpeed: PlaybackRate.clamp(speed)));
  }

  /// Moves the speed in memory so a drag follows the finger.
  ///
  /// [persistPlaybackSpeed] stores it once the slider is released, so a drag
  /// does not write the settings once per frame.
  void previewPlaybackSpeed(double speed) {
    state = state.copyWith(playbackSpeed: PlaybackRate.clamp(speed));
  }

  /// Stores the speed as it stands after a drag.
  Future<void> persistPlaybackSpeed() => replace(state);

  /// Sets the pitch factor.
  ///
  /// The value is clamped to the range the engine accepts before it is stored.
  Future<void> setPitch(double pitch) {
    return replace(state.copyWith(pitch: PlaybackRate.clamp(pitch)));
  }

  /// Moves the pitch in memory so a drag follows the finger.
  ///
  /// [persistPitch] stores it once the slider is released, so a drag does not
  /// write the settings once per frame.
  void previewPitch(double pitch) {
    state = state.copyWith(pitch: PlaybackRate.clamp(pitch));
  }

  /// Stores the pitch as it stands after a drag.
  Future<void> persistPitch() => replace(state);

  /// Whether the lyrics view translates automatically.
  Future<void> setAutoTranslateLyrics(bool enabled) {
    return replace(state.copyWith(autoTranslateLyrics: enabled));
  }

  /// Sets the translation target language; empty follows the device locale.
  Future<void> setTranslationLanguage(String code) {
    return replace(state.copyWith(translationLanguage: code));
  }

  /// Whether the player takes its colors from the album art.
  Future<void> setPlayerTintWithCover(bool enabled) {
    return replace(state.copyWith(playerTintWithCover: enabled));
  }

  /// Selects the background of the full player.
  Future<void> setPlayerBackground(PlayerBackground background) {
    return replace(state.copyWith(playerBackground: background));
  }

  /// Selects the motion of the player background.
  Future<void> setPlayerMotion(PlayerMotion motion) {
    return replace(state.copyWith(playerMotion: motion));
  }

  /// Moves the player background blur in memory so a drag follows the finger.
  ///
  /// [persistPlayerBlur] stores it once the slider is released.
  void previewPlayerBlur(double blur) {
    state = state.copyWith(playerBlur: blur.clamp(0, 50).toDouble());
  }

  /// Stores the player background blur as it stands.
  Future<void> persistPlayerBlur() => replace(state);

  /// Moves the darkening of the player background in memory.
  ///
  /// [persistPlayerDarken] stores it once the slider is released.
  void previewPlayerDarken(double darken) {
    state = state.copyWith(playerDarken: darken.clamp(0, 1).toDouble());
  }

  /// Stores the darkening of the player background as it stands.
  Future<void> persistPlayerDarken() => replace(state);

  /// Selects the shape of the player seek bar.
  Future<void> setPlayerProgressBar(PlayerProgressBar bar) {
    return replace(state.copyWith(playerProgressBar: bar));
  }

  /// Selects the handle of the player seek bar.
  Future<void> setPlayerHandle(PlayerHandle handle) {
    return replace(state.copyWith(playerHandle: handle));
  }

  /// Selects the style of the player play button.
  Future<void> setPlayerPlayButton(PlayerPlayButton button) {
    return replace(state.copyWith(playerPlayButton: button));
  }

  /// Selects the size of the player buttons.
  Future<void> setPlayerSize(PlayerSize size) {
    return replace(state.copyWith(playerSize: size));
  }

  /// Selects the size of the player previous and next buttons.
  Future<void> setPlayerPreviousNextSize(PlayerSize size) {
    return replace(state.copyWith(playerPreviousNextSize: size));
  }

  /// Sets how far holding previous or next skips.
  Future<void> setPlayerHoldSeconds(int seconds) {
    return replace(state.copyWith(playerHoldSeconds: seconds));
  }

  /// Stores which items the player technical line shows.
  Future<void> setPlayerTechnicalLine(List<PlayerTechnicalLineItem> items) {
    return replace(state.copyWith(playerTechnicalLine: items));
  }

  /// Selects the placement of the player volume bar.
  Future<void> setPlayerVolumeBar(PlayerVolumeBar bar) {
    return replace(state.copyWith(playerVolumeBar: bar));
  }

  /// Selects the meter drawn over the player cover.
  Future<void> setPlayerMeter(PlayerMeter meter) {
    return replace(state.copyWith(playerMeter: meter));
  }

  /// Selects where the player lyrics button opens the lyrics.
  Future<void> setPlayerLyricsButtonOpens(PlayerLyricsButtonOpens target) {
    return replace(state.copyWith(playerLyricsButtonOpens: target));
  }

  /// Selects the size of the player lyrics text.
  Future<void> setPlayerLyricsTextSize(PlayerSize size) {
    return replace(state.copyWith(playerLyricsTextSize: size));
  }
}
