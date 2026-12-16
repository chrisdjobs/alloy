import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/domain/equalizer.dart';

/// Maps [AppSettings] to the key/value rows of the settings table and back.
///
/// Missing or unknown values decode to their defaults, so an older or newer
/// database never breaks the app.
abstract final class SettingsCodec {
  /// Row holding the accent color as ARGB.
  static const accentArgbKey = 'accent_argb';

  /// Row holding whether the accent follows the icon color.
  static const accentFromIconKey = 'accent_from_icon';

  /// Row holding the launcher icon preset id.
  static const appIconIdKey = 'app_icon_id';

  /// Preset ids renamed after release, mapped to their current id.
  static const _renamedAppIconIds = {'evince': 'evion'};

  /// Row holding the [AppIconPack] name.
  static const iconPackKey = 'icon_pack';

  /// Row holding whether the accent follows the system colors.
  static const systemColorsEnabledKey = 'system_colors_enabled';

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

  /// Row holding the language override.
  static const localeKey = 'locale';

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

  /// Row holding whether the player takes its colors from the album art.
  static const playerTintWithCoverKey = 'player_tint_with_cover';

  /// Row holding the [PlayerBackground] name.
  static const playerBackgroundKey = 'player_background';

  /// Row holding the [PlayerMotion] name.
  static const playerMotionKey = 'player_motion';

  /// Row holding the blur of the player background.
  static const playerBlurKey = 'player_blur';

  /// Row holding how much the player background is darkened.
  static const playerDarkenKey = 'player_darken';

  /// Row holding the [PlayerProgressBar] name.
  static const playerProgressBarKey = 'player_progress_bar';

  /// Row holding the [PlayerHandle] name.
  static const playerHandleKey = 'player_handle';

  /// Row holding the [PlayerPlayButton] name.
  static const playerPlayButtonKey = 'player_play_button';

  /// Row holding the [PlayerSize] name of the player buttons.
  static const playerSizeKey = 'player_size';

  /// Row holding the [PlayerSize] name of the previous and next buttons.
  static const playerPreviousNextSizeKey = 'player_previous_next_size';

  /// Row holding the seconds that holding previous or next skips.
  static const playerHoldSecondsKey = 'player_hold_seconds';

  /// Row holding the comma-separated [PlayerTechnicalLineItem] names.
  static const playerTechnicalLineKey = 'player_technical_line';

  /// Row holding the [PlayerVolumeBar] name.
  static const playerVolumeBarKey = 'player_volume_bar';

  /// Row holding the [PlayerMeter] name.
  static const playerMeterKey = 'player_meter';

  /// Row holding the [PlayerLyricsButtonOpens] name.
  static const playerLyricsButtonOpensKey = 'player_lyrics_button_opens';

  /// Row holding the [PlayerSize] name of the lyrics text.
  static const playerLyricsTextSizeKey = 'player_lyrics_text_size';

  /// Rebuilds the settings stored in [entries].
  ///
  /// Missing or unknown rows fall back to the values of a default
  /// [AppSettings], so the model stays the single source of truth for them.
  static AppSettings decode(Map<String, String> entries) {
    const defaults = AppSettings();
    return AppSettings(
      accentArgb:
          int.tryParse(entries[accentArgbKey] ?? '') ?? defaults.accentArgb,
      accentFromIcon:
          _decodeBool(entries[accentFromIconKey]) ?? defaults.accentFromIcon,
      appIconId: _decodeAppIconId(entries[appIconIdKey]) ?? defaults.appIconId,
      iconPack:
          _decodeEnum(entries[iconPackKey], AppIconPack.values) ??
          defaults.iconPack,
      systemColorsEnabled:
          _decodeBool(entries[systemColorsEnabledKey]) ??
          defaults.systemColorsEnabled,
      searchInBarEnabled:
          _decodeBool(entries[searchInBarEnabledKey]) ??
          defaults.searchInBarEnabled,
      activeTabPillStyle:
          _decodeEnum(entries[activeTabPillStyleKey], AppTabPillStyle.values) ??
          defaults.activeTabPillStyle,
      navOrder: _decodeNavOrder(entries[navOrderKey]) ?? defaults.navOrder,
      startTab:
          _decodeEnum(entries[startTabKey], AppTab.values) ?? defaults.startTab,
      libraryStartTab:
          _decodeEnum(entries[libraryStartTabKey], LibraryStartTab.values) ??
          defaults.libraryStartTab,
      localeCode: _decodeText(entries[localeKey]) ?? defaults.localeCode,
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
      playerTintWithCover:
          _decodeBool(entries[playerTintWithCoverKey]) ??
          defaults.playerTintWithCover,
      playerBackground:
          _decodeEnum(entries[playerBackgroundKey], PlayerBackground.values) ??
          defaults.playerBackground,
      playerMotion:
          _decodeEnum(entries[playerMotionKey], PlayerMotion.values) ??
          defaults.playerMotion,
      playerBlur: _decodeBlur(entries[playerBlurKey]) ?? defaults.playerBlur,
      playerDarken:
          _decodeDarken(entries[playerDarkenKey]) ?? defaults.playerDarken,
      playerProgressBar:
          _decodeEnum(
            entries[playerProgressBarKey],
            PlayerProgressBar.values,
          ) ??
          defaults.playerProgressBar,
      playerHandle:
          _decodeEnum(entries[playerHandleKey], PlayerHandle.values) ??
          defaults.playerHandle,
      playerPlayButton:
          _decodeEnum(entries[playerPlayButtonKey], PlayerPlayButton.values) ??
          defaults.playerPlayButton,
      playerSize:
          _decodeEnum(entries[playerSizeKey], PlayerSize.values) ??
          defaults.playerSize,
      playerPreviousNextSize:
          _decodeEnum(entries[playerPreviousNextSizeKey], PlayerSize.values) ??
          defaults.playerPreviousNextSize,
      playerHoldSeconds:
          int.tryParse(entries[playerHoldSecondsKey] ?? '') ??
          defaults.playerHoldSeconds,
      playerTechnicalLine:
          _decodeTechnicalLine(entries[playerTechnicalLineKey]) ??
          defaults.playerTechnicalLine,
      playerVolumeBar:
          _decodeEnum(entries[playerVolumeBarKey], PlayerVolumeBar.values) ??
          defaults.playerVolumeBar,
      playerMeter:
          _decodeEnum(entries[playerMeterKey], PlayerMeter.values) ??
          defaults.playerMeter,
      playerLyricsButtonOpens:
          _decodeEnum(
            entries[playerLyricsButtonOpensKey],
            PlayerLyricsButtonOpens.values,
          ) ??
          defaults.playerLyricsButtonOpens,
      playerLyricsTextSize:
          _decodeEnum(entries[playerLyricsTextSizeKey], PlayerSize.values) ??
          defaults.playerLyricsTextSize,
    );
  }

  /// Rows to persist for [settings]; null values are simply absent.
  static Map<String, String> encode(AppSettings settings) {
    final accent = settings.accentArgb;
    final locale = settings.localeCode?.trim();
    final translationLanguage = settings.translationLanguage.trim();

    return {
      if (accent != null) accentArgbKey: '$accent',
      accentFromIconKey: settings.accentFromIcon ? 'true' : 'false',
      appIconIdKey: settings.appIconId,
      iconPackKey: settings.iconPack.name,
      systemColorsEnabledKey: settings.systemColorsEnabled ? 'true' : 'false',
      searchInBarEnabledKey: settings.searchInBarEnabled ? 'true' : 'false',
      activeTabPillStyleKey: settings.activeTabPillStyle.name,
      navOrderKey: settings.navOrder.map((tab) => tab.name).join(','),
      startTabKey: settings.startTab.name,
      libraryStartTabKey: settings.libraryStartTab.name,
      if (locale != null && locale.isNotEmpty) localeKey: locale,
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
      playerTintWithCoverKey: settings.playerTintWithCover ? 'true' : 'false',
      playerBackgroundKey: settings.playerBackground.name,
      playerMotionKey: settings.playerMotion.name,
      playerBlurKey: settings.playerBlur.toStringAsFixed(2),
      playerDarkenKey: settings.playerDarken.toStringAsFixed(2),
      playerProgressBarKey: settings.playerProgressBar.name,
      playerHandleKey: settings.playerHandle.name,
      playerPlayButtonKey: settings.playerPlayButton.name,
      playerSizeKey: settings.playerSize.name,
      playerPreviousNextSizeKey: settings.playerPreviousNextSize.name,
      playerHoldSecondsKey: '${settings.playerHoldSeconds}',
      playerTechnicalLineKey: settings.playerTechnicalLine
          .map((item) => item.name)
          .join(','),
      playerVolumeBarKey: settings.playerVolumeBar.name,
      playerMeterKey: settings.playerMeter.name,
      playerLyricsButtonOpensKey: settings.playerLyricsButtonOpens.name,
      playerLyricsTextSizeKey: settings.playerLyricsTextSize.name,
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

  /// Decodes the player background blur, clamped into its range.
  static double? _decodeBlur(String? value) {
    final blur = value == null ? null : double.tryParse(value);
    return blur?.clamp(0, 50).toDouble();
  }

  /// Decodes how much the player background is darkened, clamped into 0 to 1.
  static double? _decodeDarken(String? value) {
    final darken = value == null ? null : double.tryParse(value);
    return darken?.clamp(0, 1).toDouble();
  }

  /// Decodes the technical line items, in their declaration order.
  static List<PlayerTechnicalLineItem>? _decodeTechnicalLine(String? value) {
    if (value == null) return null;
    final shown = <PlayerTechnicalLineItem>{};
    for (final name in value.split(',')) {
      final item = _decodeEnum(name.trim(), PlayerTechnicalLineItem.values);
      if (item == null) return null;
      shown.add(item);
    }
    return [
      for (final item in PlayerTechnicalLineItem.values)
        if (shown.contains(item)) item,
    ];
  }

  static List<AppTab>? _decodeNavOrder(String? value) {
    if (value == null) return null;
    final ordered = <AppTab>[];
    for (final name in value.split(',')) {
      final tab = _decodeEnum(name, AppTab.values);
      if (tab != null && !ordered.contains(tab)) ordered.add(tab);
    }
    // A stored order that lost tabs (or predates one) keeps every destination.
    for (final tab in AppTab.values) {
      if (!ordered.contains(tab)) ordered.add(tab);
    }
    return ordered;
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
