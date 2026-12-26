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

/// Maps [AppSettings] to the key/value rows of the settings table and back.
///
/// Missing or unknown values decode to their defaults, so an older or newer
/// database never breaks the app.
abstract final class SettingsCodec {
  /// Row holding the accent color as ARGB.
  static const accentArgbKey = 'accent_argb';

  /// Row holding the [AccentSource] name.
  static const accentSourceKey = 'accent_source';

  /// Row holding the launcher icon preset id.
  static const appIconIdKey = 'app_icon_id';

  /// Preset ids renamed after release, mapped to their current id.
  static const _renamedAppIconIds = {'evince': 'evion'};

  /// Row holding the [AppIconPack] name.
  static const iconPackKey = 'icon_pack';

  /// Row holding whether the bottom bar shows a search button.
  static const searchInBarEnabledKey = 'search_in_bar_enabled';

  /// Row holding the [AppTabPillStyle] name.
  static const activeTabPillStyleKey = 'active_tab_pill_style';

  /// Row holding the comma-separated [AppTab] names of the bottom bar.
  static const navOrderKey = 'nav_order';

  /// Row holding the [AppTab] name the app opens on.
  static const startTabKey = 'start_tab';

  /// Row holding the [LibraryStartTab] name Library opens on.
  static const libraryStartTabKey = 'library_start_tab';

  /// Row holding the [TrackSort] name of the library tracks section.
  static const libraryTracksSortKey = 'library_tracks_sort';

  /// Row holding whether the library tracks list shows the track length.
  static const libraryShowDurationKey = 'library_show_duration';

  /// Row holding the [PlaylistSort] name of the library playlists section.
  static const libraryPlaylistsSortKey = 'library_playlists_sort';

  /// Row holding the [ArtistSort] name of the library artists section.
  static const libraryArtistsSortKey = 'library_artists_sort';

  /// Row holding the [AlbumSort] name of the library albums section.
  static const libraryAlbumsSortKey = 'library_albums_sort';

  /// Row holding the [AlbumView] name of the library albums section.
  static const libraryAlbumsViewKey = 'library_albums_view';

  /// Row holding the [AlbumColumns] name of the albums grid.
  static const libraryAlbumsColumnsKey = 'library_albums_columns';

  /// Row holding the [ArtistView] name of the library artists section.
  static const libraryArtistsViewKey = 'library_artists_view';

  /// Row holding the [ArtistGroupBy] name the artists section groups by.
  static const libraryArtistsGroupByKey = 'library_artists_group_by';

  /// Row holding whether the artists section hides its `<unknown>` row.
  static const libraryHideUnknownArtistsKey = 'library_hide_unknown_artists';

  /// Row holding whether a collaboration is split into its artists.
  static const librarySplitCollaborationsKey = 'library_split_collaborations';

  /// Row holding the comma-separated [LibraryStartTab] names in tab order.
  static const libraryTabOrderKey = 'library_tab_order';

  /// Row holding the comma-separated [LibraryStartTab] names the bar hides.
  static const hiddenLibraryTabsKey = 'hidden_library_tabs';

  /// Row holding the [LibraryTabSize] name of the library tabs.
  static const libraryTabSizeKey = 'library_tab_size';

  /// Row holding the language override.
  static const localeKey = 'locale';

  /// Row holding the folder audio downloads are saved in.
  static const downloadFolderKey = 'download_folder';

  /// Row holding whether Discover auto-plays when it opens.
  static const discoverPlayOnOpeningKey = 'discover_play_on_opening';

  /// Row holding whether leaving Discover restores the previous queue.
  static const discoverBackToMusicOnLeavingKey =
      'discover_back_to_music_on_leaving';

  /// Row holding whether the equalizer shapes the output.
  static const equalizerEnabledKey = 'equalizer_enabled';

  /// Row holding the [EqualizerPreset] name.
  static const equalizerPresetKey = 'equalizer_preset';

  /// Row holding the comma-separated equalizer gains in decibels.
  static const equalizerGainsDbKey = 'equalizer_gains_db';

  /// Row holding the playback speed factor.
  static const playbackSpeedKey = 'playback_speed';

  /// Row holding the pitch factor.
  static const pitchKey = 'pitch';

  /// Row holding whether the first-run onboarding was completed.
  static const onboardingCompletedKey = 'onboarding_completed';

  /// Row holding whether the lyrics view translates automatically.
  static const autoTranslateLyricsKey = 'auto_translate_lyrics';

  /// Row holding the target language of the lyrics translation.
  static const translationLanguageKey = 'translation_language';

  /// Row holding the newline-separated folders the device scan skips.
  static const excludedFoldersKey = 'excluded_folders';

  /// Row holding the comma-separated [HomeSection] names of Home, in order.
  static const homeSectionsKey = 'home_sections';

  /// Row holding the comma-separated [HomeSection] names Home hides.
  static const hiddenHomeSectionsKey = 'hidden_home_sections';

  /// Row holding whether the Home header glow follows the cover.
  static const homeGradientFromCoverKey = 'home_gradient_from_cover';

  /// Row holding the [WidgetShape] name.
  static const widgetShapeKey = 'widget_shape';

  /// Row holding the [WidgetBackground] name.
  static const widgetBackgroundKey = 'widget_background';

  /// Row holding the [WidgetPlayButton] name.
  static const widgetPlayButtonKey = 'widget_play_button';

  /// Row holding whether the widget shows the cover.
  static const widgetCoverEnabledKey = 'widget_cover_enabled';

  /// Row holding whether the widget shows previous and next.
  static const widgetPreviousNextEnabledKey = 'widget_previous_next_enabled';

  /// Row holding whether the widget shows the elapsed and total time.
  static const widgetTimeEnabledKey = 'widget_time_enabled';

  /// Rebuilds the settings stored in [entries].
  ///
  /// Missing or unknown rows fall back to the values of a default
  /// [AppSettings], so the model stays the single source of truth for them.
  static AppSettings decode(Map<String, String> entries) {
    const defaults = AppSettings();
    return AppSettings(
      accentArgb:
          int.tryParse(entries[accentArgbKey] ?? '') ?? defaults.accentArgb,
      accentSource:
          _decodeEnum(entries[accentSourceKey], AccentSource.values) ??
          defaults.accentSource,
      appIconId: _decodeAppIconId(entries[appIconIdKey]) ?? defaults.appIconId,
      iconPack:
          _decodeEnum(entries[iconPackKey], AppIconPack.values) ??
          defaults.iconPack,
      searchInBarEnabled:
          _decodeBool(entries[searchInBarEnabledKey]) ??
          defaults.searchInBarEnabled,
      activeTabPillStyle:
          _decodeEnum(entries[activeTabPillStyleKey], AppTabPillStyle.values) ??
          defaults.activeTabPillStyle,
      navOrder:
          _decodeNavOrder(entries[navOrderKey]) ??
          defaults.navOrder.where(isAppTabEnabled).toList(),
      startTab: _decodeAppTab(entries[startTabKey]) ?? defaults.startTab,
      libraryStartTab:
          _decodeEnum(entries[libraryStartTabKey], LibraryStartTab.values) ??
          defaults.libraryStartTab,
      libraryTracksSort:
          _decodeEnum(entries[libraryTracksSortKey], TrackSort.values) ??
          defaults.libraryTracksSort,
      libraryShowDuration:
          _decodeBool(entries[libraryShowDurationKey]) ??
          defaults.libraryShowDuration,
      libraryPlaylistsSort:
          _decodeEnum(entries[libraryPlaylistsSortKey], PlaylistSort.values) ??
          defaults.libraryPlaylistsSort,
      libraryArtistsSort:
          _decodeEnum(entries[libraryArtistsSortKey], ArtistSort.values) ??
          defaults.libraryArtistsSort,
      libraryAlbumsSort:
          _decodeEnum(entries[libraryAlbumsSortKey], AlbumSort.values) ??
          defaults.libraryAlbumsSort,
      libraryAlbumsView:
          _decodeEnum(entries[libraryAlbumsViewKey], AlbumView.values) ??
          defaults.libraryAlbumsView,
      libraryAlbumsColumns:
          _decodeEnum(entries[libraryAlbumsColumnsKey], AlbumColumns.values) ??
          defaults.libraryAlbumsColumns,
      libraryArtistsView:
          _decodeEnum(entries[libraryArtistsViewKey], ArtistView.values) ??
          defaults.libraryArtistsView,
      libraryArtistsGroupBy:
          _decodeEnum(
            entries[libraryArtistsGroupByKey],
            ArtistGroupBy.values,
          ) ??
          defaults.libraryArtistsGroupBy,
      libraryHideUnknownArtists:
          _decodeBool(entries[libraryHideUnknownArtistsKey]) ??
          defaults.libraryHideUnknownArtists,
      librarySplitCollaborations:
          _decodeBool(entries[librarySplitCollaborationsKey]) ??
          defaults.librarySplitCollaborations,
      libraryTabOrder:
          _decodeLibraryTabOrder(entries[libraryTabOrderKey]) ??
          defaults.libraryTabOrder,
      hiddenLibraryTabs:
          _decodeHiddenLibraryTabs(entries[hiddenLibraryTabsKey]) ??
          defaults.hiddenLibraryTabs,
      libraryTabSize:
          _decodeEnum(entries[libraryTabSizeKey], LibraryTabSize.values) ??
          defaults.libraryTabSize,
      localeCode: _decodeText(entries[localeKey]) ?? defaults.localeCode,
      downloadFolder:
          _decodeText(entries[downloadFolderKey]) ?? defaults.downloadFolder,
      discoverPlayOnOpening:
          _decodeBool(entries[discoverPlayOnOpeningKey]) ??
          defaults.discoverPlayOnOpening,
      discoverBackToMusicOnLeaving:
          _decodeBool(entries[discoverBackToMusicOnLeavingKey]) ??
          defaults.discoverBackToMusicOnLeaving,
      equalizerEnabled:
          _decodeBool(entries[equalizerEnabledKey]) ??
          defaults.equalizerEnabled,
      equalizerPreset:
          _decodeEnum(entries[equalizerPresetKey], EqualizerPreset.values) ??
          defaults.equalizerPreset,
      equalizerGainsDb:
          _decodeGains(entries[equalizerGainsDbKey]) ??
          defaults.equalizerGainsDb,
      playbackSpeed:
          _decodeRate(entries[playbackSpeedKey]) ?? defaults.playbackSpeed,
      pitch: _decodeRate(entries[pitchKey]) ?? defaults.pitch,
      autoTranslateLyrics:
          _decodeBool(entries[autoTranslateLyricsKey]) ??
          defaults.autoTranslateLyrics,
      translationLanguage:
          _decodeText(entries[translationLanguageKey]) ??
          defaults.translationLanguage,
      onboardingCompleted:
          _decodeBool(entries[onboardingCompletedKey]) ??
          defaults.onboardingCompleted,
      excludedFolders:
          _decodeFolders(entries[excludedFoldersKey]) ??
          defaults.excludedFolders,
      homeSections:
          _decodeHomeOrder(entries[homeSectionsKey]) ?? defaults.homeSections,
      hiddenHomeSections:
          _decodeHiddenHomeSections(entries[hiddenHomeSectionsKey]) ??
          defaults.hiddenHomeSections,
      homeGradientFromCover:
          _decodeBool(entries[homeGradientFromCoverKey]) ??
          defaults.homeGradientFromCover,
      widgetShape:
          _decodeEnum(entries[widgetShapeKey], WidgetShape.values) ??
          defaults.widgetShape,
      widgetBackground:
          _decodeEnum(entries[widgetBackgroundKey], WidgetBackground.values) ??
          defaults.widgetBackground,
      widgetPlayButton:
          _decodeEnum(entries[widgetPlayButtonKey], WidgetPlayButton.values) ??
          defaults.widgetPlayButton,
      widgetCoverEnabled:
          _decodeBool(entries[widgetCoverEnabledKey]) ??
          defaults.widgetCoverEnabled,
      widgetPreviousNextEnabled:
          _decodeBool(entries[widgetPreviousNextEnabledKey]) ??
          defaults.widgetPreviousNextEnabled,
      widgetTimeEnabled:
          _decodeBool(entries[widgetTimeEnabledKey]) ??
          defaults.widgetTimeEnabled,
    );
  }

  /// Rows to persist for [settings]; null values are simply absent.
  static Map<String, String> encode(AppSettings settings) {
    final accent = settings.accentArgb;
    final locale = settings.localeCode?.trim();
    final downloadFolder = settings.downloadFolder?.trim();
    final translationLanguage = settings.translationLanguage.trim();

    return {
      if (accent != null) accentArgbKey: '$accent',
      accentSourceKey: settings.accentSource.name,
      appIconIdKey: settings.appIconId,
      iconPackKey: settings.iconPack.name,
      searchInBarEnabledKey: settings.searchInBarEnabled ? 'true' : 'false',
      activeTabPillStyleKey: settings.activeTabPillStyle.name,
      navOrderKey: settings.navOrder
          .where(isAppTabEnabled)
          .map((tab) => tab.name)
          .join(','),
      startTabKey: settings.startTab.name,
      libraryStartTabKey: settings.libraryStartTab.name,
      libraryTracksSortKey: settings.libraryTracksSort.name,
      libraryShowDurationKey: settings.libraryShowDuration ? 'true' : 'false',
      libraryPlaylistsSortKey: settings.libraryPlaylistsSort.name,
      libraryArtistsSortKey: settings.libraryArtistsSort.name,
      libraryAlbumsSortKey: settings.libraryAlbumsSort.name,
      libraryAlbumsViewKey: settings.libraryAlbumsView.name,
      libraryAlbumsColumnsKey: settings.libraryAlbumsColumns.name,
      libraryArtistsViewKey: settings.libraryArtistsView.name,
      libraryArtistsGroupByKey: settings.libraryArtistsGroupBy.name,
      libraryHideUnknownArtistsKey: settings.libraryHideUnknownArtists
          ? 'true'
          : 'false',
      librarySplitCollaborationsKey: settings.librarySplitCollaborations
          ? 'true'
          : 'false',
      libraryTabOrderKey: settings.libraryTabOrder
          .map((tab) => tab.name)
          .join(','),
      if (settings.hiddenLibraryTabs.isNotEmpty)
        hiddenLibraryTabsKey: settings.hiddenLibraryTabs
            .map((tab) => tab.name)
            .join(','),
      libraryTabSizeKey: settings.libraryTabSize.name,
      if (locale != null && locale.isNotEmpty) localeKey: locale,
      if (downloadFolder != null && downloadFolder.isNotEmpty)
        downloadFolderKey: downloadFolder,
      discoverPlayOnOpeningKey: settings.discoverPlayOnOpening
          ? 'true'
          : 'false',
      discoverBackToMusicOnLeavingKey: settings.discoverBackToMusicOnLeaving
          ? 'true'
          : 'false',
      equalizerEnabledKey: settings.equalizerEnabled ? 'true' : 'false',
      equalizerPresetKey: settings.equalizerPreset.name,
      equalizerGainsDbKey: settings.equalizerGainsDb
          .map((gain) => gain.toStringAsFixed(1))
          .join(','),
      playbackSpeedKey: '${settings.playbackSpeed}',
      pitchKey: '${settings.pitch}',
      autoTranslateLyricsKey: settings.autoTranslateLyrics ? 'true' : 'false',
      if (translationLanguage.isNotEmpty)
        translationLanguageKey: translationLanguage,
      onboardingCompletedKey: settings.onboardingCompleted ? 'true' : 'false',
      if (settings.excludedFolders.isNotEmpty)
        excludedFoldersKey: settings.excludedFolders.join('\n'),
      homeSectionsKey: settings.homeSections
          .map((section) => section.name)
          .join(','),
      if (settings.hiddenHomeSections.isNotEmpty)
        hiddenHomeSectionsKey: settings.hiddenHomeSections
            .map((section) => section.name)
            .join(','),
      homeGradientFromCoverKey: settings.homeGradientFromCover
          ? 'true'
          : 'false',
      widgetShapeKey: settings.widgetShape.name,
      widgetBackgroundKey: settings.widgetBackground.name,
      widgetPlayButtonKey: settings.widgetPlayButton.name,
      widgetCoverEnabledKey: settings.widgetCoverEnabled ? 'true' : 'false',
      widgetPreviousNextEnabledKey: settings.widgetPreviousNextEnabled
          ? 'true'
          : 'false',
      widgetTimeEnabledKey: settings.widgetTimeEnabled ? 'true' : 'false',
    };
  }

  /// Decodes a speed or pitch factor, clamped into the supported range.
  static double? _decodeRate(String? value) {
    final rate = value == null ? null : double.tryParse(value);
    return rate == null ? null : PlaybackRate.clamp(rate);
  }

  /// Decodes the stored curve; a malformed or incomplete one is dropped.
  static List<double>? _decodeGains(String? value) {
    if (value == null) return null;
    final gains = <double>[];
    for (final part in value.split(',')) {
      final gain = double.tryParse(part.trim());
      if (gain == null) return null;
      gains.add(EqualizerBands.clampGain(gain));
    }
    return EqualizerBands.fits(gains) ? gains : null;
  }

  /// Decodes the newline-separated folders; blank and repeated ones are
  /// dropped.
  static List<String>? _decodeFolders(String? value) {
    if (value == null) return null;
    final folders = <String>[];
    for (final part in value.split('\n')) {
      final folder = part.trim();
      if (folder.isNotEmpty && !folders.contains(folder)) folders.add(folder);
    }
    return folders;
  }

  /// Decodes the stored Home order; unknown names are dropped and sections
  /// missing from it (or added after the order was stored) keep their place
  /// at the end, so no section is ever lost.
  static List<HomeSection>? _decodeHomeOrder(String? value) {
    if (value == null) return null;
    final ordered = <HomeSection>[];
    for (final name in value.split(',')) {
      final section = _decodeEnum(name.trim(), HomeSection.values);
      if (section != null && !ordered.contains(section)) ordered.add(section);
    }
    for (final section in HomeSection.values) {
      if (!ordered.contains(section)) ordered.add(section);
    }
    return ordered;
  }

  /// Decodes the stored Home sections the listener hid; a present but blank
  /// value is an empty list, while a missing key returns null so the caller
  /// falls back to the model defaults.
  static List<HomeSection>? _decodeHiddenHomeSections(String? value) {
    if (value == null) return null;
    final hidden = <HomeSection>[];
    for (final name in value.split(',')) {
      final section = _decodeEnum(name.trim(), HomeSection.values);
      if (section != null && !hidden.contains(section)) hidden.add(section);
    }
    return hidden;
  }

  /// Decodes the stored library tab order; unknown names are dropped and tabs
  /// missing from it (or added after the order was stored) keep their place
  /// at the end, so no tab is ever lost.
  static List<LibraryStartTab>? _decodeLibraryTabOrder(String? value) {
    if (value == null) return null;
    final ordered = <LibraryStartTab>[];
    for (final name in value.split(',')) {
      final tab = _decodeEnum(name.trim(), LibraryStartTab.values);
      if (tab != null && !ordered.contains(tab)) ordered.add(tab);
    }
    for (final tab in LibraryStartTab.values) {
      if (!ordered.contains(tab)) ordered.add(tab);
    }
    return ordered;
  }

  /// Decodes the stored library tabs the listener hid; a present but blank
  /// value is an empty list, while a missing key returns null so the caller
  /// falls back to the model defaults.
  static List<LibraryStartTab>? _decodeHiddenLibraryTabs(String? value) {
    if (value == null) return null;
    final hidden = <LibraryStartTab>[];
    for (final name in value.split(',')) {
      final tab = _decodeEnum(name.trim(), LibraryStartTab.values);
      if (tab != null && !hidden.contains(tab)) hidden.add(tab);
    }
    return hidden;
  }

  static List<AppTab>? _decodeNavOrder(String? value) {
    if (value == null) return null;
    final ordered = <AppTab>[];
    for (final name in value.split(',')) {
      final tab = _decodeEnum(name, AppTab.values);
      if (tab != null && isAppTabEnabled(tab) && !ordered.contains(tab)) {
        ordered.add(tab);
      }
    }
    // A stored order that lost tabs (or predates one) keeps every destination
    // this build can show.
    for (final tab in enabledAppTabs) {
      if (!ordered.contains(tab)) ordered.add(tab);
    }
    return ordered;
  }

  /// Decodes a destination, dropping tabs this build does not show.
  static AppTab? _decodeAppTab(String? value) {
    final tab = _decodeEnum(value, AppTab.values);
    return tab != null && isAppTabEnabled(tab) ? tab : null;
  }

  static bool? _decodeBool(String? value) {
    return switch (value) {
      'true' => true,
      'false' => false,
      _ => null,
    };
  }

  /// Decodes the launcher icon id, following renames of a preset.
  static String? _decodeAppIconId(String? value) {
    final id = _decodeText(value);
    return id == null ? null : _renamedAppIconIds[id] ?? id;
  }

  static String? _decodeText(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  static T? _decodeEnum<T extends Enum>(String? value, List<T> values) {
    if (value == null) return null;
    for (final candidate in values) {
      if (candidate.name == value) return candidate;
    }
    return null;
  }
}
