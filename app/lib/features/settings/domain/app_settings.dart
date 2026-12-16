import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/settings/domain/equalizer.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_settings.freezed.dart';

/// Top-level destinations, in the order the router registers their branches.
enum AppTab {
  /// Home.
  home,

  /// Discover.
  discover,

  /// Library.
  library,

  /// Settings hub, shown as "Me".
  me,
}

/// Icon packs the user can switch between.
enum AppIconPack {
  /// Lucide outline icons, the default.
  lucide,

  /// The Material icon set.
  material,
}

/// Colors of the active tab pill in the bottom bar.
enum AppTabPillStyle {
  /// Gradient of the active app icon preset.
  iconColors,

  /// Accent color of the theme.
  accent,
}

/// Section of the library the app shows by default.
enum LibraryStartTab {
  /// Every track.
  tracks,

  /// Playlists: favorites and the lists created by the listener.
  playlists,

  /// Artists.
  artists,

  /// Albums.
  albums,
}

/// Background of the full player.
enum PlayerBackground {
  /// The album art, blurred.
  blurredCover,

  /// A gradient built from the cover's colors.
  coverGradient,

  /// Plain black.
  black,
}

/// Motion of the player background.
enum PlayerMotion {
  /// The background stays still.
  still,

  /// A slow drift.
  slow,

  /// The default drift.
  normal,

  /// A fast drift.
  fast,
}

/// Shape of the player seek bar.
enum PlayerProgressBar {
  /// The Material slider.
  material,

  /// A thin line.
  thin,

  /// A wave.
  wave,

  /// The waveform of the song.
  songWaveform,
}

/// Handle of the player seek bar.
enum PlayerHandle {
  /// No handle.
  none,

  /// A round handle.
  circle,

  /// A pill-shaped handle.
  pill,
}

/// Style of the player play button.
enum PlayerPlayButton {
  /// A filled circle.
  circle,

  /// A rounded square.
  rounded,

  /// An outlined shape.
  outline,

  /// Only the glyph.
  iconOnly,
}

/// Size of a player control.
enum PlayerSize {
  /// Small.
  small,

  /// Medium.
  medium,

  /// Large.
  large,
}

/// Placement of the player volume bar.
enum PlayerVolumeBar {
  /// No volume bar.
  off,

  /// Below the controls.
  below,

  /// Beside the cover.
  besideCover,

  /// A volume button.
  button,
}

/// Meter drawn over the player cover.
enum PlayerMeter {
  /// No meter.
  none,

  /// A live spectrum.
  spectrum,

  /// Peak meters.
  peaks,

  /// Loudness.
  loudness,
}

/// Where the player lyrics button opens the lyrics.
enum PlayerLyricsButtonOpens {
  /// Inside the player.
  inPlayer,

  /// On a full screen.
  fullScreen,
}

/// Item of the player technical line.
enum PlayerTechnicalLineItem {
  /// Sample rate in kHz.
  khz,

  /// Bitrate in kbps.
  kbps,

  /// Audio format.
  format,

  /// Position in the queue, n/N.
  position,
}

/// Visual and behavioural preferences owned by the user.
///
/// Pure Dart on purpose: the settings feature stores and exposes them, while
/// the UI maps them to colors and widgets.
@freezed
abstract class AppSettings with _$AppSettings {
  /// Creates the settings.
  // Freezed only recognizes the class name in redirecting factories.
  // ignore: unnecessary_type_name_in_constructor
  const factory AppSettings({
    /// Accent color as ARGB; null keeps the design default.
    int? accentArgb,

    /// Whether the accent follows the dominant color of the app icon.
    @Default(true) bool accentFromIcon,

    /// Launcher icon preset id; unknown ids fall back to the build default.
    @Default('default') String appIconId,

    /// Icon pack drawn by [AppIconPack].
    @Default(AppIconPack.lucide) AppIconPack iconPack,

    /// Whether the accent follows the phone's Material You colors.
    @Default(false) bool systemColorsEnabled,

    /// Whether the bottom bar shows a search button.
    @Default(false) bool searchInBarEnabled,

    /// Colors of the active tab pill in the bottom bar.
    @Default(AppTabPillStyle.iconColors) AppTabPillStyle activeTabPillStyle,

    /// Visual order of the bottom bar.
    @Default([AppTab.home, AppTab.discover, AppTab.library, AppTab.me])
    List<AppTab> navOrder,

    /// Destination the app opens on.
    @Default(AppTab.home) AppTab startTab,

    /// Section of the library shown when Library opens.
    @Default(LibraryStartTab.tracks) LibraryStartTab libraryStartTab,

    /// Language override; null follows the system locale.
    String? localeCode,

    /// Whether Discover starts previewing as soon as it opens.
    @Default(false) bool discoverPlayOnOpening,

    /// Whether leaving Discover restores the queue that was playing before.
    @Default(true) bool discoverBackToMusicOnLeaving,

    /// Whether the equalizer shapes the output.
    @Default(true) bool equalizerEnabled,

    /// Preset the equalizer curve comes from; [EqualizerPreset.flat] until one
    /// is picked.
    @Default(EqualizerPreset.flat) EqualizerPreset equalizerPreset,

    /// Gain in decibels of each band, in the order of
    /// [EqualizerBands.frequencies].
    @Default(EqualizerBands.flatGains) List<double> equalizerGainsDb,

    /// Playback speed, where [PlaybackRate.normal] leaves the sound untouched.
    @Default(PlaybackRate.normal) double playbackSpeed,

    /// Pitch factor, where [PlaybackRate.normal] keeps the original key.
    @Default(PlaybackRate.normal) double pitch,

    /// Whether the lyrics view translates the lines when it opens.
    @Default(false) bool autoTranslateLyrics,

    /// Target language of the lyrics translation; empty follows the device.
    @Default('') String translationLanguage,

    /// Whether the first-run onboarding was completed.
    @Default(false) bool onboardingCompleted,

    /// Folder names or path fragments the device scan skips.
    @Default(<String>[]) List<String> excludedFolders,

    /// Whether the player takes its colors from the album art.
    @Default(true) bool playerTintWithCover,

    /// Background of the full player.
    @Default(PlayerBackground.blurredCover) PlayerBackground playerBackground,

    /// Motion of the player background.
    @Default(PlayerMotion.slow) PlayerMotion playerMotion,

    /// Blur of the player background, from 0 to 50.
    @Default(32.0) double playerBlur,

    /// How much the player background is darkened, from 0 to 1.
    @Default(0.4) double playerDarken,

    /// Shape of the player seek bar.
    @Default(PlayerProgressBar.songWaveform)
    PlayerProgressBar playerProgressBar,

    /// Handle of the player seek bar.
    @Default(PlayerHandle.none) PlayerHandle playerHandle,

    /// Style of the player play button.
    @Default(PlayerPlayButton.circle) PlayerPlayButton playerPlayButton,

    /// Size of the player buttons.
    @Default(PlayerSize.medium) PlayerSize playerSize,

    /// Size of the player previous and next buttons.
    @Default(PlayerSize.small) PlayerSize playerPreviousNextSize,

    /// Seconds that holding previous or next skips.
    @Default(5) int playerHoldSeconds,

    /// Items shown in the player technical line.
    @Default([
      PlayerTechnicalLineItem.khz,
      PlayerTechnicalLineItem.kbps,
      PlayerTechnicalLineItem.format,
      PlayerTechnicalLineItem.position,
    ])
    List<PlayerTechnicalLineItem> playerTechnicalLine,

    /// Placement of the player volume bar.
    @Default(PlayerVolumeBar.off) PlayerVolumeBar playerVolumeBar,

    /// Meter drawn over the player cover.
    @Default(PlayerMeter.none) PlayerMeter playerMeter,

    /// Where the player lyrics button opens the lyrics.
    @Default(PlayerLyricsButtonOpens.inPlayer)
    PlayerLyricsButtonOpens playerLyricsButtonOpens,

    /// Size of the player lyrics text.
    @Default(PlayerSize.medium) PlayerSize playerLyricsTextSize,
  }) = _AppSettings;
}
