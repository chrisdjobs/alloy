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

    /// Visual order of the bottom bar.
    @Default([AppTab.home, AppTab.discover, AppTab.library, AppTab.me])
    List<AppTab> navOrder,

    /// Destination the app opens on.
    @Default(AppTab.home) AppTab startTab,

    /// Language override; null follows the system locale.
    String? localeCode,

    /// Whether Discover starts previewing as soon as it opens.
    @Default(false) bool discoverPlayOnOpening,

    /// Whether leaving Discover restores the queue that was playing before.
    @Default(true) bool discoverBackToMusicOnLeaving,

    /// Whether the equalizer shapes the output.
    @Default(true) bool equalizerEnabled,

    /// Preset the equalizer curve comes from; [EqualizerPreset.custom] until
    /// one is picked.
    @Default(EqualizerPreset.custom) EqualizerPreset equalizerPreset,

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
  }) = _AppSettings;
}
