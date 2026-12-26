import 'package:alloy/features/downloader/domain/downloader_config.dart';
import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/album_view.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
import 'package:alloy/features/library/domain/library_tab_size.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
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

  /// Lossless downloader, only available when the downloader flag is on.
  downloader,

  /// Settings hub, shown as "Me".
  me,
}

/// Whether [tab] is available in this build.
bool isAppTabEnabled(AppTab tab) {
  return switch (tab) {
    AppTab.downloader => losslessDownloaderEnabled,
    _ => true,
  };
}

/// Destinations available in this build, in router branch order.
List<AppTab> get enabledAppTabs => [
  for (final tab in AppTab.values)
    if (isAppTabEnabled(tab)) tab,
];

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

  /// Gradient of the playing track's cover color.
  cover,
}

/// Where the accent color comes from; exactly one source at a time.
enum AccentSource {
  /// Fixed color picked from the palette.
  manual,

  /// Dominant color of the app icon.
  icon,

  /// Phone's Material You colors (wallpaper-based, Android 12+).
  system,

  /// Dominant color of the playing track's cover.
  cover,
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

/// Shapes of the Android home-screen widget.
enum WidgetShape {
  /// A wide bar with the cover filling the whole bar behind the text and
  /// controls.
  bar,

  /// A card with the cover as a rounded square on the left of the track text.
  square,

  /// The cover flush against the left edge, with the content beside it.
  coverEdge,
}

/// Backgrounds of the Android home-screen widget.
enum WidgetBackground {
  /// Tint taken from the cover's dominant color.
  coverColor,

  /// The cover blurred behind the content.
  blurredCover,

  /// A dark shade.
  dark,

  /// A translucent shade that lets the wallpaper through.
  translucent,
}

/// Play button colors of the Android home-screen widget.
enum WidgetPlayButton {
  /// Plain white.
  white,

  /// The accent color of the theme.
  accent,
}

/// Section of the Home screen the listener can show, hide and reorder.
enum HomeSection {
  /// Quick access tiles of the header.
  quickAccess,

  /// Generated mixes carousel.
  mixesForYou,

  /// Tracks added to the library recently.
  recentlyPlayed,

  /// Ranking of the most played tracks.
  mostPlayed,

  /// Listening activity chart.
  activity,

  /// Library statistics card.
  statistics,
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
    /// Accent color as ARGB; null keeps the design default. Only used while
    /// [accentSource] is [AccentSource.manual].
    int? accentArgb,

    /// Source of the accent color; the sources exclude each other.
    @Default(AccentSource.icon) AccentSource accentSource,

    /// Launcher icon preset id; unknown ids fall back to the build default.
    @Default('default') String appIconId,

    /// Icon pack drawn by [AppIconPack].
    @Default(AppIconPack.lucide) AppIconPack iconPack,

    /// Whether the bottom bar shows a search button.
    @Default(false) bool searchInBarEnabled,

    /// Colors of the active tab pill in the bottom bar.
    @Default(AppTabPillStyle.cover) AppTabPillStyle activeTabPillStyle,

    /// Visual order of the bottom bar.
    @Default([
      AppTab.home,
      AppTab.discover,
      AppTab.library,
      AppTab.downloader,
      AppTab.me,
    ])
    List<AppTab> navOrder,

    /// Destination the app opens on.
    @Default(AppTab.home) AppTab startTab,

    /// Section of the library shown when Library opens.
    @Default(LibraryStartTab.tracks) LibraryStartTab libraryStartTab,

    /// Order of the tracks section of the library.
    @Default(TrackSort.titleAscending) TrackSort libraryTracksSort,

    /// Whether every track row of the library shows the track length.
    @Default(false) bool libraryShowDuration,

    /// Order of the playlists section of the library.
    @Default(PlaylistSort.titleAscending) PlaylistSort libraryPlaylistsSort,

    /// Order of the artists section of the library.
    @Default(ArtistSort.titleAscending) ArtistSort libraryArtistsSort,

    /// Order of the albums section of the library.
    @Default(AlbumSort.titleAscending) AlbumSort libraryAlbumsSort,

    /// Layout of the albums section of the library.
    @Default(AlbumView.circles) AlbumView libraryAlbumsView,

    /// Covers per row of the albums grid.
    @Default(AlbumColumns.three) AlbumColumns libraryAlbumsColumns,

    /// Layout of the artists section of the library.
    @Default(ArtistView.grid) ArtistView libraryArtistsView,

    /// Credited tag the artists section groups tracks by.
    @Default(ArtistGroupBy.songArtist) ArtistGroupBy libraryArtistsGroupBy,

    /// Whether the artists section drops its `<unknown>` row.
    @Default(false) bool libraryHideUnknownArtists,

    /// Whether a collaboration credit is split into each credited artist.
    @Default(false) bool librarySplitCollaborations,

    /// Display order of the library tabs; every tab is listed.
    @Default([
      LibraryStartTab.tracks,
      LibraryStartTab.playlists,
      LibraryStartTab.artists,
      LibraryStartTab.albums,
    ])
    List<LibraryStartTab> libraryTabOrder,

    /// Library tabs the listener switched off.
    @Default(<LibraryStartTab>[]) List<LibraryStartTab> hiddenLibraryTabs,

    /// Size of the library tab labels.
    @Default(LibraryTabSize.large) LibraryTabSize libraryTabSize,

    /// Language override; null follows the system locale.
    String? localeCode,

    /// Folder audio downloads are saved in, as a path or a storage access
    /// framework URI; null keeps the default Downloads/Alloy.
    String? downloadFolder,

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

    /// Display order of the Home sections; every section is listed.
    @Default([
      HomeSection.quickAccess,
      HomeSection.mixesForYou,
      HomeSection.recentlyPlayed,
      HomeSection.mostPlayed,
      HomeSection.activity,
      HomeSection.statistics,
    ])
    List<HomeSection> homeSections,

    /// Home sections the listener switched off.
    @Default(<HomeSection>[]) List<HomeSection> hiddenHomeSections,

    /// Whether the Home header glow follows the playing track's cover instead
    /// of the active app icon preset.
    @Default(true) bool homeGradientFromCover,

    /// Shape of the Android home-screen widget.
    @Default(WidgetShape.square) WidgetShape widgetShape,

    /// Background of the Android home-screen widget.
    @Default(WidgetBackground.coverColor) WidgetBackground widgetBackground,

    /// Color of the widget's play button.
    @Default(WidgetPlayButton.accent) WidgetPlayButton widgetPlayButton,

    /// Whether the widget shows the song's cover.
    @Default(true) bool widgetCoverEnabled,

    /// Whether the widget shows previous and next next to play.
    @Default(true) bool widgetPreviousNextEnabled,

    /// Whether the widget shows elapsed and total time.
    @Default(false) bool widgetTimeEnabled,
  }) = _AppSettings;
}
