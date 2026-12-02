// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Alloy';

  @override
  String get homeTitle => 'Home';

  @override
  String get discoverTitle => 'Discover';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryTracks => 'Tracks';

  @override
  String get libraryPlaylists => 'Playlists';

  @override
  String get libraryArtists => 'Artists';

  @override
  String get libraryAlbums => 'Albums';

  @override
  String get libraryOptions => 'Library options';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Tracks, albums, artists';

  @override
  String get noSearchResults => 'No results';

  @override
  String get recentSearches => 'Recent searches';

  @override
  String get clearHistory => 'Clear history';

  @override
  String get sortBy => 'Sort';

  @override
  String get sortTitleAscending => 'A-Z';

  @override
  String get sortTitleDescending => 'Z-A';

  @override
  String get sortOldestAdded => 'Oldest added';

  @override
  String get sortAlbum => 'Album';

  @override
  String get sortArtist => 'Artist';

  @override
  String get sortDuration => 'Duration';

  @override
  String get showDuration => 'Show duration';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get generalTitle => 'General';

  @override
  String get accentColor => 'Accent color';

  @override
  String get iconsSection => 'Icons';

  @override
  String get appIconSection => 'App icon';

  @override
  String get appIconHint => 'The new icon is applied when you leave Alloy.';

  @override
  String get iconNameDefault => 'Default';

  @override
  String get iconNameCpunk => 'cpunk';

  @override
  String get accentFromIcon => 'Icon Color';

  @override
  String get accentFromIconSubtitle =>
      'The accent takes your app icon\'s colour and changes with it.';

  @override
  String appearanceSummary(String iconPack) {
    return 'Accent color · $iconPack';
  }

  @override
  String get iconPackLucide => 'Lucide';

  @override
  String get iconPackMaterial => 'Material';

  @override
  String get languageTitle => 'Language';

  @override
  String get systemLanguage => 'System language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get musicAndStorageTitle => 'Music and storage';

  @override
  String get musicFolders => 'Music folders';

  @override
  String get chooseFolderHint => 'Where Alloy looks for your music';

  @override
  String get rescanLibraryHint => 'Look for new files in the same folder';

  @override
  String trackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
      zero: 'No tracks',
    );
    return '$_temp0';
  }

  @override
  String albumCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums',
      one: '1 album',
      zero: 'No albums',
    );
    return '$_temp0';
  }

  @override
  String libraryStats(String tracks, String albums) {
    return '$tracks · $albums';
  }

  @override
  String musicFoldersSummary(String tracks) {
    return 'Folders · $tracks';
  }

  @override
  String get meTitle => 'Me';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get privacySummary =>
      'No accounts or telemetry. Everything stays on this device.';

  @override
  String get privacyDataSection => 'Your data';

  @override
  String get privacyLocalBody =>
      'Alloy has no accounts, no telemetry and no tracking. Your library, playlists and settings live only on this device.';

  @override
  String get privacyOfflineBody =>
      'The app works fully offline. Nothing is uploaded and there are no analytics services.';

  @override
  String get privacyLicensesSection => 'Open source';

  @override
  String get openSourceLicenses => 'Open source licenses';

  @override
  String get openSourceLicensesHint => 'Fonts and other bundled software';

  @override
  String get audioTitle => 'Audio';

  @override
  String get equalizerSection => 'Equalizer';

  @override
  String get equalizerPresetsSection => 'Presets';

  @override
  String get equalizerBandsSection => 'Bands';

  @override
  String get equalizerEnabledTitle => 'Equalizer on';

  @override
  String get equalizerEnabledDescription => 'Applies the curve to the output.';

  @override
  String get equalizerReset => 'Reset';

  @override
  String get equalizerPresetBassBoost => 'Bass boost';

  @override
  String get equalizerPresetTrebleBoost => 'Treble boost';

  @override
  String get equalizerPresetDance => 'Dance';

  @override
  String get equalizerPresetClassical => 'Classical';

  @override
  String get equalizerPresetRock => 'Rock';

  @override
  String get equalizerPresetPop => 'Pop';

  @override
  String get equalizerPresetJazz => 'Jazz';

  @override
  String get equalizerPresetCustom => 'Custom';

  @override
  String get audioPendingHint =>
      'The playback options below are designed, but they are not wired to the player yet.';

  @override
  String get audioSpeedSection => 'Speed';

  @override
  String get audioSpeedHint => 'Voices keep their pitch';

  @override
  String get audioPitchSection => 'Pitch';

  @override
  String get audioPitchDescription =>
      'Changes the key, not the speed: play along in another tuning.';

  @override
  String get audioEvenVolumeSection => 'Even volume';

  @override
  String get audioEvenVolumeDescription =>
      'Plays every song at a similar volume, so you don\'t reach for the volume buttons between an old record and a new one.';

  @override
  String get audioCrossfadeSection => 'Crossfade';

  @override
  String get audioCrossfadeDescription =>
      'The end of a song blends into the start of the next one.';

  @override
  String get audioNoGapsSection => 'No gaps';

  @override
  String get audioNoGapsDescription =>
      'Songs follow each other with no silence, so live and concept albums play as one flow.';

  @override
  String get audioFadeOnPauseSection => 'Fade on pause';

  @override
  String get audioFadeOnPauseDescription =>
      'Pausing turns the sound down over a third of a second instead of cutting it, and resuming brings it back up.';

  @override
  String get audioPauseAtZeroVolumeSection => 'Pause at zero volume';

  @override
  String get audioPauseAtZeroVolumeDescription =>
      'Turn the volume all the way down and the music pauses. Turn it up and it carries on.';

  @override
  String get audioShuffleSpreadsSection => 'Shuffle that spreads';

  @override
  String get audioShuffleSpreadsDescription =>
      'On shuffle, avoids two songs in a row by the same artist or from the same album whenever it can.';

  @override
  String get aboutTitle => 'About';

  @override
  String get developerSection => 'Developer';

  @override
  String get logsTitle => 'Logs';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get chooseFolder => 'Choose folder';

  @override
  String get scanning => 'Scanning…';

  @override
  String get noTracksFound => 'No tracks found';

  @override
  String get error => 'Error';

  @override
  String get next => 'Next';

  @override
  String get retry => 'Retry';

  @override
  String get close => 'Close';

  @override
  String get share => 'Share';

  @override
  String get queue => 'Queue';

  @override
  String get queueEmpty => 'The queue is empty';

  @override
  String get previous => 'Previous';

  @override
  String get stopPlayback => 'Stop playback';

  @override
  String get moreOptions => 'More options';

  @override
  String get nowPlaying => 'Now playing';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get repeat => 'Repeat';

  @override
  String get repeatOne => 'Repeat one';

  @override
  String get repeatOff => 'Repeat off';

  @override
  String get playNext => 'Play next';

  @override
  String get addToQueue => 'Add to queue';

  @override
  String queuePosition(int position, int total) {
    return '$position of $total';
  }

  @override
  String audioQuality(String sampleRate, String bitrate, String format) {
    return '$sampleRate kHz · $bitrate kbps · $format';
  }

  @override
  String get shuffleAll => 'Shuffle all';

  @override
  String get favorites => 'Favorites';

  @override
  String get rescanLibrary => 'Rescan library';

  @override
  String get recentlyAdded => 'Recently added';

  @override
  String get discoverBack => 'Back';

  @override
  String get discoverPass => 'Pass';

  @override
  String get discoverSave => 'Save';

  @override
  String get discoverDiveIn => 'Dive in';

  @override
  String get discoverNew => 'New';

  @override
  String get discoverForgotten => 'Forgotten';

  @override
  String get discoverSecondGo => 'Second go';

  @override
  String get saveComingSoon => 'Favorites are coming soon';

  @override
  String get discoverEmptyFilter => 'No tracks in this filter';

  @override
  String get discoverPlayOnOpening => 'Play on opening';

  @override
  String get discoverPlayOnOpeningSubtitle =>
      'Previews start as soon as you open Discover. Off: they wait for play.';

  @override
  String get discoverBackToMusicOnLeaving => 'Back to your music on leaving';

  @override
  String get discoverBackToMusicOnLeavingSubtitle =>
      'Your queue comes back where it was when you leave Discover. Off: what Discover was playing keeps playing.';

  @override
  String get mixesForYou => 'Mixes for you';

  @override
  String get mixOnRotationTitle => 'Your rotation';

  @override
  String get mixOnRotationSubtitle => 'What you keep coming back to';

  @override
  String get mixDeepCutsTitle => 'Deep cuts';

  @override
  String get mixDeepCutsSubtitle => 'Hidden gems from your library';

  @override
  String get mostPlayed => 'Most played';

  @override
  String get week => 'Week';

  @override
  String get month => 'Month';

  @override
  String playCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays',
      one: '1 play',
      zero: 'No plays',
    );
    return '$_temp0';
  }

  @override
  String get seeAll => 'See all';

  @override
  String get activity => 'Activity';

  @override
  String get statistics => 'Statistics';

  @override
  String get today => 'Today';

  @override
  String get thisWeek => 'This week';

  @override
  String get streak => 'Streak';

  @override
  String dayCount(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
      zero: '0 days',
    );
    return '$_temp0';
  }

  @override
  String durationHoursMinutes(int hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get totalLength => 'Length';

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String get lyrics => 'Lyrics';

  @override
  String get lyricsSynced => 'Synced';

  @override
  String get lyricsTextOnly => 'Text only';

  @override
  String get lyricsNone => 'No lyrics';

  @override
  String lyricsStat(int count, int percent) {
    return '$count · $percent%';
  }

  @override
  String get lyricsNotFound => 'No lyrics for this song';

  @override
  String get writeOrPaste => 'Write or paste';

  @override
  String get importLrc => 'Import .lrc';

  @override
  String get itsInstrumental => 'It\'s instrumental';

  @override
  String get lyricsOptions => 'Lyrics options';

  @override
  String get searchSyncedLyrics => 'Search synced lyrics by default';

  @override
  String get searchSyncedLyricsDescription =>
      'When off, only the lyrics stored in the file metadata are used.';

  @override
  String get translateLyrics => 'Translate to your language automatically';

  @override
  String get translateLyricsDescription =>
      'The translation appears under each line with Google Translate.';

  @override
  String get lyricsTranslationSection => 'Lyrics translation';

  @override
  String get autoTranslateLyrics => 'Auto-translate lyrics';

  @override
  String get autoTranslateLyricsSubtitle =>
      'Shows a translation under each line when the lyrics view opens.';

  @override
  String get translationLanguage => 'Translation language';

  @override
  String get translationUnavailable => 'Translation unavailable';

  @override
  String get translatingLyrics => 'Translating…';

  @override
  String get playlist => 'Playlist';

  @override
  String get playlistsEmpty => 'Your playlists appear here';

  @override
  String get createPlaylist => 'New playlist';

  @override
  String get renamePlaylist => 'Rename playlist';

  @override
  String get playlistName => 'Playlist name';

  @override
  String get deletePlaylist => 'Delete playlist';

  @override
  String deletePlaylistConfirm(String name) {
    return 'Delete \"$name\"? Its tracks stay in your library.';
  }

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get playlistEmpty => 'This playlist is empty';

  @override
  String get addToPlaylist => 'Add to playlist';

  @override
  String get newPlaylistName => 'New playlist name';

  @override
  String get favorite => 'Favorite';

  @override
  String get unfavorite => 'Remove from favorites';
}
