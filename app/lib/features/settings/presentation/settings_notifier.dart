import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/app_icon_switcher.dart';
import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/album_view.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
import 'package:alloy/features/library/domain/library_tab_size.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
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

  /// Stores the order of the library tracks section.
  Future<void> setLibraryTracksSort(TrackSort sort) {
    return replace(state.copyWith(libraryTracksSort: sort));
  }

  /// Whether every track row of the library shows the track length.
  Future<void> setLibraryShowDuration(bool enabled) {
    return replace(state.copyWith(libraryShowDuration: enabled));
  }

  /// Stores the order of the library playlists section.
  Future<void> setLibraryPlaylistsSort(PlaylistSort sort) {
    return replace(state.copyWith(libraryPlaylistsSort: sort));
  }

  /// Stores the order of the library artists section.
  Future<void> setLibraryArtistsSort(ArtistSort sort) {
    return replace(state.copyWith(libraryArtistsSort: sort));
  }

  /// Stores the order of the library albums section.
  Future<void> setLibraryAlbumsSort(AlbumSort sort) {
    return replace(state.copyWith(libraryAlbumsSort: sort));
  }

  /// Selects the layout of the library albums section.
  Future<void> setLibraryAlbumsView(AlbumView view) {
    return replace(state.copyWith(libraryAlbumsView: view));
  }

  /// Selects the covers per row of the albums grid.
  Future<void> setLibraryAlbumsColumns(AlbumColumns columns) {
    return replace(state.copyWith(libraryAlbumsColumns: columns));
  }

  /// Selects the layout of the library artists section.
  Future<void> setLibraryArtistsView(ArtistView view) {
    return replace(state.copyWith(libraryArtistsView: view));
  }

  /// Selects the tag the artists section groups tracks by.
  Future<void> setLibraryArtistsGroupBy(ArtistGroupBy groupBy) {
    return replace(state.copyWith(libraryArtistsGroupBy: groupBy));
  }

  /// Whether the artists section hides its `<unknown>` row.
  Future<void> setLibraryHideUnknownArtists(bool hide) {
    return replace(state.copyWith(libraryHideUnknownArtists: hide));
  }

  /// Whether a collaboration credit is split into its artists.
  Future<void> setLibrarySplitCollaborations(bool split) {
    return replace(state.copyWith(librarySplitCollaborations: split));
  }

  /// Stores the display order of the library tabs.
  Future<void> setLibraryTabOrder(List<LibraryStartTab> order) {
    return replace(state.copyWith(libraryTabOrder: order));
  }

  /// Stores the library tabs the bar hides.
  Future<void> setHiddenLibraryTabs(List<LibraryStartTab> tabs) {
    return replace(state.copyWith(hiddenLibraryTabs: tabs));
  }

  /// Selects the size of the library tab labels.
  Future<void> setLibraryTabSize(LibraryTabSize size) {
    return replace(state.copyWith(libraryTabSize: size));
  }

  /// Stores the display order of the Home sections.
  Future<void> setHomeSections(List<HomeSection> sections) {
    return replace(state.copyWith(homeSections: sections));
  }

  /// Stores the Home sections the listener switched off.
  Future<void> setHiddenHomeSections(List<HomeSection> sections) {
    return replace(state.copyWith(hiddenHomeSections: sections));
  }

  /// Whether the Home header glow follows the playing track's cover.
  Future<void> setHomeGradientFromCover(bool enabled) {
    return replace(state.copyWith(homeGradientFromCover: enabled));
  }

  /// Selects the shape of the Android home-screen widget.
  Future<void> setWidgetShape(WidgetShape shape) {
    return replace(state.copyWith(widgetShape: shape));
  }

  /// Selects the background of the Android home-screen widget.
  Future<void> setWidgetBackground(WidgetBackground background) {
    return replace(state.copyWith(widgetBackground: background));
  }

  /// Selects the color of the widget's play button.
  Future<void> setWidgetPlayButton(WidgetPlayButton button) {
    return replace(state.copyWith(widgetPlayButton: button));
  }

  /// Whether the widget shows the song's cover.
  Future<void> setWidgetCoverEnabled(bool enabled) {
    return replace(state.copyWith(widgetCoverEnabled: enabled));
  }

  /// Whether the widget shows previous and next next to play.
  Future<void> setWidgetPreviousNextEnabled(bool enabled) {
    return replace(state.copyWith(widgetPreviousNextEnabled: enabled));
  }

  /// Whether the widget shows elapsed and total time.
  Future<void> setWidgetTimeEnabled(bool enabled) {
    return replace(state.copyWith(widgetTimeEnabled: enabled));
  }

  /// Switches between the icon packs.
  Future<void> setIconPack(AppIconPack pack) {
    return replace(state.copyWith(iconPack: pack));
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
  /// Picking a color also switches the accent source to
  /// [AccentSource.manual], so the other sources are turned off.
  Future<void> setAccent(int? argb) {
    return replace(
      state.copyWith(accentArgb: argb, accentSource: AccentSource.manual),
    );
  }

  /// Picks where the accent color comes from; the sources exclude each other.
  Future<void> setAccentSource(AccentSource source) {
    return replace(state.copyWith(accentSource: source));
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

  /// Sets the folder audio downloads are saved in; null restores the default.
  Future<void> setDownloadFolder(String? folder) {
    return replace(state.copyWith(downloadFolder: folder));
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
}
