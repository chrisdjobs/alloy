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
  String get sortYearNewest => 'Year, newest';

  @override
  String get sortYearOldest => 'Year, oldest';

  @override
  String get mostTracks => 'Most tracks';

  @override
  String get mostAlbums => 'Most albums';

  @override
  String get showDuration => 'Show duration';

  @override
  String get libraryView => 'View';

  @override
  String get viewCircles => 'Circles';

  @override
  String get viewRounded => 'Rounded';

  @override
  String get viewList => 'List';

  @override
  String get viewGrid => 'Grid';

  @override
  String get libraryColumns => 'Columns';

  @override
  String get libraryGroupBy => 'Group by';

  @override
  String get songArtist => 'Song artist';

  @override
  String get hideUnknown => 'Hide <unknown>';

  @override
  String get splitCollaborations => 'Split collaborations';

  @override
  String get libraryTabs => 'Tabs';

  @override
  String get libraryTabsHint => 'Show, hide and reorder the library tabs';

  @override
  String get genres => 'Genres';

  @override
  String get libraryTabSize => 'Tab size';

  @override
  String get tabSizeLarge => 'Large';

  @override
  String get tabSizeMedium => 'Medium';

  @override
  String get tabSizeSmall => 'Small';

  @override
  String get unknownArtist => '<unknown>';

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
  String get systemColors => 'System colors';

  @override
  String get accentSourceCover => 'Album cover color';

  @override
  String get accentSourceNote => 'The accent has one source at a time.';

  @override
  String get accentSourceCoverHint =>
      'Uses the main color of the playing track\'s cover as the app\'s accent color. Since the whole app repaints when the song changes, animations may run slower.';

  @override
  String get bottomBarSection => 'Bottom bar';

  @override
  String get bottomBarHint =>
      'Drag to change the order of the tabs (top = left).';

  @override
  String get searchInBar => 'Search in the bar';

  @override
  String get searchInBarSubtitle =>
      'A magnifier at the end of the bottom bar: the search opens with the keyboard ready.';

  @override
  String get openAppOn => 'Open Alloy on';

  @override
  String get libraryStartTab => 'In Library, the tab';

  @override
  String get activeTabPill => 'Active tab pill';

  @override
  String get activeTabPillIconColors => 'Your icon\'s colors';

  @override
  String get activeTabPillAccent => 'Accent';

  @override
  String get activeTabPillCover => 'Cover color';

  @override
  String appearanceSummary(String iconPack) {
    return 'Accent color · $iconPack';
  }

  @override
  String homeSectionsSummary(int visible, int total) {
    return '$visible of $total sections visible';
  }

  @override
  String widgetAppearanceSummary(String shape, String background) {
    return '$shape · $background';
  }

  @override
  String get iconPackLucide => 'Lucide';

  @override
  String get iconPackMaterial => 'Material';

  @override
  String get widgetTitle => 'Widget';

  @override
  String get optionBar => 'Bar';

  @override
  String get optionBlurredCover => 'Blurred cover';

  @override
  String get optionCoverColor => 'Cover color';

  @override
  String get optionDark => 'Dark';

  @override
  String get shapeSection => 'Shape';

  @override
  String get backgroundSection => 'Background';

  @override
  String get playButtonSection => 'Play button';

  @override
  String get coverSection => 'Cover';

  @override
  String get previousNext => 'Previous and next';

  @override
  String get widgetShapeSquare => 'Square';

  @override
  String get widgetShapeCoverEdge => 'Cover at the edge';

  @override
  String get widgetBackgroundTranslucent => 'Translucent';

  @override
  String get widgetPlayWhite => 'White';

  @override
  String get widgetPlayAccent => 'Accent';

  @override
  String get widgetCoverDescription => 'The song\'s cover in the widget';

  @override
  String get widgetPreviousNextDescription =>
      'The previous and next buttons next to play';

  @override
  String get widgetTime => 'Time';

  @override
  String get widgetTimeDescription =>
      'Elapsed and total time, ticking while it plays';

  @override
  String get widgetPreviewTitle => 'Midnight Drive';

  @override
  String get widgetPreviewArtist => 'Alloy';

  @override
  String get widgetPreviewHint =>
      'A low widget keeps the controls in a row; a taller square stacks them. A narrow widget hides previous and next (Android 12+).';

  @override
  String get homeHeaderSection => 'Header';

  @override
  String get homeHeaderTitle => 'Title';

  @override
  String get homeHeaderLogo => 'Logo';

  @override
  String get homeHeaderIconGlow => 'Your icon\'s glow';

  @override
  String get homeHeaderCoverGlow => 'Your cover\'s glow';

  @override
  String get homeSectionsHint =>
      'Drag to change the order; switch off what you don\'t want to see.';

  @override
  String get homeSectionQuickAccess => 'Quick access';

  @override
  String get homeSectionRecentlyPlayed => 'Recently played';

  @override
  String get languageTitle => 'Language';

  @override
  String get globalLanguage => 'App Language';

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
  String get downloadFolderSection => 'Downloads';

  @override
  String get downloadFolderTitle => 'Download folder';

  @override
  String get downloadFolderDefault => 'Downloads/Alloy';

  @override
  String get downloadFolderPickFailed =>
      'The download folder could not be chosen.';

  @override
  String get downloadFolderSheetHint =>
      'Choose where downloaded music is saved';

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
  String musicStorageSummary(String tracks, String albums, String size) {
    return '$tracks · $albums · $size';
  }

  @override
  String get storageLibrarySize => 'Library size';

  @override
  String storageFreeSpace(String size) {
    return '$size free on the device';
  }

  @override
  String get musicAccessSection => 'Music access';

  @override
  String get musicAccessDeniedTitle => 'Alloy can\'t read your music';

  @override
  String get musicAccessGranted => 'Alloy can read your music';

  @override
  String get musicAccessGrantedBody =>
      'Audio access is on. Rescan the folder after adding new files.';

  @override
  String get musicAccessDeniedBody =>
      'Turn on audio access so Alloy can read the music stored on this device.';

  @override
  String get musicAccessAllow => 'Allow access';

  @override
  String get musicAccessOpenSettings => 'Open system settings';

  @override
  String get deviceScanSection => 'Device scan';

  @override
  String get scanDevice => 'Scan device';

  @override
  String get scanDeviceHint =>
      'Finds the music on your phone, skipping non-music folders';

  @override
  String scanDeviceProgress(int read, int found) {
    return 'Scanning $read of $found';
  }

  @override
  String get excludedFoldersTitle => 'Excluded folders';

  @override
  String excludedFoldersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count custom folders',
      one: '1 custom folder',
      zero: 'Automatic folders only',
    );
    return '$_temp0';
  }

  @override
  String get excludedFoldersBody =>
      'The device scan skips these folders and any other you add here, by name or path.';

  @override
  String get excludedFoldersAddHint => 'Folder name or path';

  @override
  String get excludedFoldersAddAction => 'Add folder';

  @override
  String get excludedFoldersCustomSection => 'Your folders';

  @override
  String get excludedFoldersEmpty => 'No folders added yet.';

  @override
  String get excludedFoldersAutomaticSection => 'Always skipped';

  @override
  String get excludedFoldersRemove => 'Remove folder';

  @override
  String get storageCleanupSection => 'Free space';

  @override
  String get duplicatesTitle => 'Duplicates';

  @override
  String get duplicatesSubtitle => 'The same song more than once';

  @override
  String duplicatesSummary(int count, String size) {
    return '$count · $size';
  }

  @override
  String get duplicatesEmpty => 'No duplicates found';

  @override
  String duplicatesCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies',
      one: '1 copy',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesKeep => 'Don\'t delete';

  @override
  String get duplicatesInclude => 'Include';

  @override
  String duplicatesDeleteCopies(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count copies',
      one: 'Delete 1 copy',
    );
    return '$_temp0 · $size';
  }

  @override
  String get duplicatesDeleteTitle => 'Delete copies?';

  @override
  String duplicatesDeleteConfirm(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delete $count files ($size) from this device? This cannot be undone.',
      one: 'Delete 1 file ($size) from this device? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get duplicatesVersionsNote =>
      'Different versions («Live», «Remix», «Acoustic»...) don\'t count as duplicates.';

  @override
  String get duplicatesKeptNote =>
      'Playlists, favorites and play history move to the copy you keep.';

  @override
  String get notListenedTitle => 'Not listened to';

  @override
  String get notListenedSubtitle => 'The ones you pass on or never finish';

  @override
  String notListenedSummary(int count, String size) {
    return '$count · $size';
  }

  @override
  String get notListenedEmpty => 'Every track has been played';

  @override
  String notListenedTabAll(int count) {
    return 'All $count';
  }

  @override
  String notListenedTabPassed(int count) {
    return 'Passed $count';
  }

  @override
  String notListenedTabUnfinished(int count) {
    return 'Unfinished $count';
  }

  @override
  String get notListenedDescription =>
      'Tracks sitting on this device that you don\'t listen to. The biggest first.';

  @override
  String get notListenedBadge => 'You never finished it';

  @override
  String notListenedAddedOn(String date) {
    return 'added $date';
  }

  @override
  String notListenedDelete(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count tracks',
      one: 'Delete 1 track',
    );
    return '$_temp0 · $size';
  }

  @override
  String get notListenedDeleteTitle => 'Delete tracks?';

  @override
  String notListenedDeleteConfirm(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delete $count tracks ($size) from this device? This cannot be undone.',
      one: 'Delete 1 track ($size) from this device? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get notListenedEmptyAll => 'No tracks';

  @override
  String get notListenedEmptyPassed => 'No tracks passed yet';

  @override
  String get notListenedEmptyUnfinished => 'Nothing left unfinished';

  @override
  String get meTitle => 'Me';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get preferencesSection => 'Preferences';

  @override
  String get libraryDataSection => 'Library and data';

  @override
  String get appSection => 'App';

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
  String get audioOutputTitle => 'Audio output';

  @override
  String get audioOutputSystemHint =>
      'Android decides the route. This shows the output in use.';

  @override
  String get audioOutputSystemSettings => 'Open sound settings';

  @override
  String get audioOutputEmpty => 'No audio outputs available.';

  @override
  String get audioOutputAutomatic => 'System default';

  @override
  String get audioOutputThisDevice => 'This device';

  @override
  String get audioOutputHeadphones => 'Headphones';

  @override
  String get audioOutputBluetooth => 'Bluetooth';

  @override
  String get audioOutputUsb => 'USB';

  @override
  String get audioOutputOther => 'Other output';

  @override
  String get audioOutputFailed => 'Could not change the audio output';

  @override
  String get audioOutputSettingsFailed => 'Could not open the sound settings';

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
  String get equalizerPresetFlat => 'Flat';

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
  String get audioCrossfadeSection => 'Crossfade';

  @override
  String get audioCrossfadeDescription =>
      'The end of a song blends into the start of the next one.';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutDescription =>
      'Alloy is your local music player. It plays the tracks you already own, stored on this device, with no accounts and nothing leaving it.';

  @override
  String get versionLabel => 'Version';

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
  String get errorTitle => 'Something went wrong';

  @override
  String get errorMessage =>
      'Alloy hit an unexpected problem. Restart the app to keep listening.';

  @override
  String get errorRestart => 'Restart';

  @override
  String get errorDetails => 'Details';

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
  String get sleepTimer => 'Sleep timer';

  @override
  String get sleepTimerEndOfTrack => 'At the end of this track';

  @override
  String get sleepTimerCustom => 'Custom time';

  @override
  String sleepTimerMinutes(int count) {
    return '$count min';
  }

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
  String get topPlayed => 'Top played';

  @override
  String get topPlayedEmpty => 'No tracks played yet';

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
  String get seeLess => 'See less';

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

  @override
  String get viewAlbum => 'View album';

  @override
  String get viewArtist => 'View artist';

  @override
  String get shareSong => 'Share song';

  @override
  String get shareCardCover => 'Cover';

  @override
  String get shareCardDetails => 'Details';

  @override
  String get shareCardLyrics => 'Lyrics';

  @override
  String get shareFormatStory => 'Story';

  @override
  String get shareFormatSquare => 'Square';

  @override
  String get shareWithAudio => 'With audio';

  @override
  String get sharePickLines => 'Pick lines';

  @override
  String get sharePickLinesHint => 'Tap the first line, then the last one.';

  @override
  String get shareDone => 'Done';

  @override
  String get shareStarts => 'Starts';

  @override
  String get shareEnds => 'Ends';

  @override
  String shareSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String shareSegmentSummary(int seconds, int total) {
    return '$seconds s of $total';
  }

  @override
  String get shareSegmentHint =>
      'Drag the selection to move it; drag its ends to trim it.';

  @override
  String get sharePreview => 'Preview';

  @override
  String get shareStopPreview => 'Stop';

  @override
  String get sharePreviewUnavailable => 'Could not play this segment';

  @override
  String shareLinesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
      zero: 'No lines',
    );
    return '$_temp0';
  }

  @override
  String get shareLineHint =>
      'Or tap lines: outside the stretch they extend it; on an end, they shorten it.';

  @override
  String get shareCopyText => 'Copy text';

  @override
  String get shareCopied => 'Text copied';

  @override
  String get shareSaved => 'Files saved';

  @override
  String shareSavedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String get shareSaveFailed => 'Could not save the share files';

  @override
  String get shareShareFailed => 'Could not share';

  @override
  String get sharePreparing => 'Preparing…';

  @override
  String get shareNoLyrics => 'No lyrics to pick';

  @override
  String get shareNoAudio => 'This track has no audio to share';

  @override
  String get shareJustFound => 'Just found it';

  @override
  String get shareEarlier => 'One second earlier';

  @override
  String get shareLater => 'One second later';

  @override
  String get shareStyleVivid => 'Vivid';

  @override
  String get shareStyleMuted => 'Muted';

  @override
  String get shareStyleDark => 'Dark';

  @override
  String get shareStyleDusk => 'Dusk';

  @override
  String get shareOpen => 'Open';

  @override
  String get editTrack => 'Edit track';

  @override
  String get trackTitle => 'Title';

  @override
  String get trackArtist => 'Artist';

  @override
  String get trackAlbum => 'Album';

  @override
  String get trackAlbumArtist => 'Album artist';

  @override
  String get trackGenre => 'Genre';

  @override
  String get trackYear => 'Year';

  @override
  String get trackNumber => 'Track';

  @override
  String get trackDisc => 'Disc';

  @override
  String get trackCover => 'Cover';

  @override
  String get trackCoverHint =>
      'Only this song; kept in Alloy, the file isn\'t changed.';

  @override
  String get trackCoverChange => 'Change';

  @override
  String get details => 'Details';

  @override
  String get detailFile => 'File';

  @override
  String get detailFolder => 'Folder';

  @override
  String get detailFormat => 'Format';

  @override
  String get detailSize => 'Size';

  @override
  String get detailLength => 'Length';

  @override
  String get detailAdded => 'Added';

  @override
  String get detailPlayed => 'Played';

  @override
  String get detailNever => 'Never yet';

  @override
  String get useAsRingtone => 'Use as ringtone';

  @override
  String get hideFromLibrary => 'Hide from Library';

  @override
  String get hideFromStatistics => 'Hide from statistics';

  @override
  String ringtoneApplied(String title) {
    return '\"$title\" is now your ringtone.';
  }

  @override
  String get ringtonePermissionRequired =>
      'Allow Alloy to change system settings, then choose the track again.';

  @override
  String get ringtoneUnsupported =>
      'Changing the ringtone is only available on Android 10 and later.';

  @override
  String trackHiddenFromLibrary(String title) {
    return '\"$title\" is hidden from the library.';
  }

  @override
  String trackShownInLibrary(String title) {
    return '\"$title\" is back in the library.';
  }

  @override
  String trackHiddenFromStatistics(String title) {
    return '\"$title\" is hidden from the statistics.';
  }

  @override
  String trackShownInStatistics(String title) {
    return '\"$title\" is back in the statistics.';
  }

  @override
  String get deleteFromPhone => 'Delete from phone';

  @override
  String deleteFromPhoneConfirm(String title) {
    return 'Delete \"$title\" from this device? This cannot be undone.';
  }

  @override
  String get pinOnTop => 'Pin on top';

  @override
  String get editArtist => 'Edit artist';

  @override
  String get editAlbum => 'Edit album';

  @override
  String get select => 'Select';

  @override
  String get selectAll => 'Select all';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get all => 'All';

  @override
  String deleteArtistConfirm(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delete all $count tracks of \"$name\" from this device? This cannot be undone.',
      one:
          'Delete the track of \"$name\" from this device? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String deleteAlbumConfirm(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delete all $count tracks of \"$title\" from this device? This cannot be undone.',
      one:
          'Delete the track of \"$title\" from this device? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String deleteSelectionConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delete these $count tracks from this device? This cannot be undone.',
      one: 'Delete this track from this device? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingWelcomeTitle => 'Welcome to Alloy';

  @override
  String get onboardingWelcomeBody =>
      'Your music, the way you stored it. No accounts, no ads, and nothing leaves this device.';

  @override
  String get onboardingWelcomeAction => 'Get started';

  @override
  String get onboardingTipsTitle => 'Before you press play';

  @override
  String get onboardingTipsBody =>
      'A few gestures that make the player feel like yours.';

  @override
  String get onboardingTipQueueTitle => 'The queue is a tap away';

  @override
  String get onboardingTipQueueBody =>
      'Open it from the player to see what comes next and jump straight to any track.';

  @override
  String get onboardingTipDiscoverTitle => 'Rediscover your library';

  @override
  String get onboardingTipDiscoverBody =>
      'Discover plays 30 seconds from the middle of each song, so old favorites come back without the intro.';

  @override
  String get onboardingTipLyricsTitle => 'Lyrics that follow';

  @override
  String get onboardingTipLyricsBody =>
      'When a file carries lyrics they scroll in time. When it doesn\'t, Alloy looks them up while the song plays.';

  @override
  String get onboardingTipMiniPlayerTitle => 'The mini-player stays close';

  @override
  String get onboardingTipMiniPlayerBody =>
      'Tap it to open the full player; swipe down to return to what you were doing.';

  @override
  String get onboardingAccentTitle => 'Make it yours';

  @override
  String get onboardingAccentBody =>
      'Pick the color of buttons and highlights. You can change it anytime in Appearance.';

  @override
  String get onboardingNotificationsTitle => 'Controls within reach';

  @override
  String get onboardingNotificationsBody =>
      'Allow notifications to pause, skip and go back from the lock screen and the notification shade.';

  @override
  String get onboardingNotificationsAllow => 'Allow notifications';

  @override
  String get onboardingNotificationsNotNow => 'Not now';

  @override
  String get onboardingNotificationsDenied =>
      'Notifications are off. You can turn them on later in the system settings; playback still works without them.';

  @override
  String get onboardingNotificationsOpenSettings => 'Open system settings';

  @override
  String get onboardingMusicTitle => 'Your library starts here';

  @override
  String get onboardingMusicBody =>
      'Alloy builds your library from your audio files. On Android it scans the whole device, skipping folders that are not music, like WhatsApp and voice recordings; on other platforms, choose the folder with your music.';

  @override
  String get onboardingMusicChoose => 'Choose folder';

  @override
  String get onboardingMusicScanning => 'Looking for music…';

  @override
  String onboardingMusicReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks ready',
      one: '1 track ready',
      zero: 'No tracks yet',
    );
    return '$_temp0';
  }

  @override
  String get onboardingMusicChange => 'Change folder';

  @override
  String get onboardingMusicSkipForNow => 'Continue without music';

  @override
  String get onboardingMusicPermissionDenied =>
      'Alloy can\'t read your files without that permission. You can try again or continue with an empty library.';

  @override
  String get onboardingMusicError =>
      'That folder couldn\'t be read. Try another one or continue with an empty library.';

  @override
  String get onboardingRetry => 'Try again';

  @override
  String get onboardingDoneTitle => 'All set';

  @override
  String get onboardingDoneBody => 'Press play. Your library is one tap away.';

  @override
  String get onboardingDoneAction => 'Let\'s go';

  @override
  String get profileBackupTitle => 'Profile backup';

  @override
  String get profileBackupSummary =>
      'Settings, lists and statistics for another device';

  @override
  String get profileExportTitle => 'Export profile';

  @override
  String get profileExportBody =>
      'Save a file with your settings, lists, saved lyrics and listening history. Your music files are not included: the new device scans its own folders.';

  @override
  String get profileExportIncludesTitle => 'What the file includes';

  @override
  String get profileSettingsSection => 'Settings and appearance';

  @override
  String get profileSettingsHint =>
      'Accent color, icon pack, app icon, language, audio, playback and Discover.';

  @override
  String get profileListsSection => 'Lists and favorites';

  @override
  String get profileListsHint =>
      'Your playlists and favorite tracks. The new device looks each song up in its own library.';

  @override
  String get profileStatisticsSection => 'Listening statistics';

  @override
  String get profileStatisticsHint =>
      'Play history, so the most played, the activity chart and the streak carry over.';

  @override
  String get profileLyricsSection => 'Saved lyrics';

  @override
  String get profileLyricsHint =>
      'The lyrics Alloy saved from tags or online, with their translations. They make the file bigger.';

  @override
  String get profileExcludedFoldersSection => 'Excluded folders';

  @override
  String get profileExcludedFoldersHint => 'The folders the device scan skips.';

  @override
  String get profileExportAction => 'Save profile file';

  @override
  String get profileExportSaving => 'Saving…';

  @override
  String profileExportedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String get profileExportFailed => 'Could not save the profile file';

  @override
  String get profileExportNote =>
      'The file is readable text: anyone with it can see your lists and settings. Keep it somewhere safe.';

  @override
  String get profileImportSection => 'Moving to another phone?';

  @override
  String get profileImportSummary =>
      'Use a profile file saved on another device';

  @override
  String get profileImportTitle => 'Import profile';

  @override
  String get profileImportBody =>
      'Choose the file you exported on the other device. You decide what to bring over before anything changes.';

  @override
  String get profileImportChoose => 'Choose profile file';

  @override
  String get profileImportReading => 'Reading…';

  @override
  String get profileImportFileHint => 'Only .json files exported by Alloy';

  @override
  String get profileImportInvalid => 'That file is not a valid Alloy profile';

  @override
  String get profileImportNewer =>
      'This profile was created by a newer version of Alloy';

  @override
  String get profileImportDialogTitle => 'What do you want to import?';

  @override
  String get profileImportDialogBody =>
      'Only the marked categories change on this device. Everything else keeps its current value.';

  @override
  String get profileImportSettings => 'Settings and appearance';

  @override
  String get profileImportSettingsHint =>
      'Accent, icons, language, audio and playback.';

  @override
  String get profileImportLists => 'Lists and favorites';

  @override
  String get profileImportListsHint =>
      'Playlists and favorite tracks found in this library.';

  @override
  String get profileImportExcludedFolders => 'Excluded folders';

  @override
  String get profileImportExcludedFoldersHint =>
      'Replaces the folders this device skips when scanning.';

  @override
  String get profileImportStatistics => 'Listening statistics';

  @override
  String get profileImportStatisticsHint =>
      'Adds the imported plays to the history; existing plays are kept.';

  @override
  String get profileImportLyrics => 'Saved lyrics';

  @override
  String get profileImportLyricsHint =>
      'Restores the saved lyrics and translations found in this library.';

  @override
  String get profileImportAction => 'Import selected';

  @override
  String get profileImportNothingSelected => 'Select at least one category';

  @override
  String get profileImportFailed => 'Could not import the profile';

  @override
  String get profileImportReportTitle => 'Profile imported';

  @override
  String profileImportReportLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lists',
      one: '1 list',
      zero: 'No lists',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportTracks(int count) {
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
  String profileImportReportFavorites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count favorites',
      one: '1 favorite',
      zero: 'No favorites',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportPlays(int count) {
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
  String profileImportReportLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs with lyrics',
      one: '1 song with lyrics',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportTranslations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count translations',
      one: '1 translation',
    );
    return '$_temp0';
  }

  @override
  String profileImportReportMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks were not found in this library',
      one: '1 track was not found in this library',
    );
    return '$_temp0';
  }

  @override
  String get profileImportReportNothing =>
      'There was nothing to import into this device';

  @override
  String get updatesTitle => 'Updates';

  @override
  String get updatesSummary => 'Check for a new release';

  @override
  String get updatesNotificationsTitle => 'Notify me about new versions';

  @override
  String get updatesNotificationsSummary =>
      'Checks once a day and posts a notification when a release is available.';

  @override
  String get updatesNotificationsDenied =>
      'Notifications are off. Turn them on in the system settings to get update alerts.';

  @override
  String get updatesNotificationTitle => 'New Alloy version available';

  @override
  String updatesNotificationBody(String version) {
    return 'Version $version is ready to install.';
  }

  @override
  String get updatesNotificationChannelDescription =>
      'One alert a day when a new version is published.';

  @override
  String get updatesCheck => 'Check for updates';

  @override
  String get updatesChecking => 'Checking for updates…';

  @override
  String get updatesUpToDate => 'You are on the latest version';

  @override
  String updatesAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String updatesInstalled(String version) {
    return 'Installed version: $version';
  }

  @override
  String get updatesNotes => 'What\'s new';

  @override
  String get updatesLater => 'Later';

  @override
  String get updatesUpdate => 'Update';

  @override
  String get updatesDownloading => 'Downloading…';

  @override
  String get updatesReady => 'The download finished. Install it now.';

  @override
  String get updatesInstall => 'Install';

  @override
  String get updatesPermissionTitle => 'Allow installs from Alloy';

  @override
  String get updatesPermissionBody =>
      'Android needs your permission to install apps from Alloy. Open the settings and turn on installs for this app.';

  @override
  String get updatesOpenSettings => 'Open settings';

  @override
  String get updatesInstalling => 'Opening the installer…';

  @override
  String get updatesFailed => 'The update failed. Try again.';

  @override
  String get downloaderTitle => 'Fetch';

  @override
  String get downloaderIntro =>
      'Search a song or album and download it with its tags, cover and synced lyrics.';

  @override
  String get downloaderSearchHint => 'Song or album';

  @override
  String get downloaderSearchFailed => 'The catalog could not be searched.';

  @override
  String get downloaderNoResults => 'No matches found';

  @override
  String get downloaderAlbumsSection => 'Albums';

  @override
  String get downloaderTracksSection => 'Tracks';

  @override
  String get downloaderDownloadTrack => 'Download track';

  @override
  String get downloaderDownloadAlbum => 'Download album';

  @override
  String get downloaderQueueTitle => 'Download queue';

  @override
  String get downloaderQueueQueued => 'Queued';

  @override
  String get downloaderQueueCancelled => 'Cancelled';

  @override
  String get downloaderQueueEmpty => 'Nothing is queued';

  @override
  String downloaderQueueSummaryActive(int current, int total) {
    return 'Downloading $current of $total';
  }

  @override
  String downloaderQueueFailedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed',
      one: '1 failed',
    );
    return '$_temp0';
  }

  @override
  String downloaderBatchCounter(int current, int total) {
    return '$current of $total';
  }

  @override
  String downloaderBatchResult(int success, int total) {
    return '$success of $total downloaded';
  }

  @override
  String get downloaderSuccess => 'Download complete';

  @override
  String get downloaderFailed => 'Download failed';

  @override
  String get downloaderCancelled => 'Download cancelled';

  @override
  String downloaderSavedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String downloaderFileSize(String size) {
    return 'Size: $size';
  }

  @override
  String downloaderProgress(String received, String total) {
    return 'Downloading $received of $total';
  }

  @override
  String get downloaderWarningCover =>
      'The cover could not be downloaded; the file has no cover.';

  @override
  String get downloaderWarningLyrics =>
      'The lyrics were empty or not valid LRC; they were not embedded.';

  @override
  String get downloaderWarningMetadata =>
      'The file was saved, but its tags could not be written.';

  @override
  String get downloaderErrorNetwork => 'The audio could not be downloaded.';

  @override
  String get downloaderErrorNotAudio =>
      'The server did not return a valid audio file.';

  @override
  String get downloaderErrorFileSystem => 'The file could not be saved.';

  @override
  String get downloaderErrorInvalidInput => 'The track has no valid audio URL.';

  @override
  String get downloaderErrorCancelled => 'The download was cancelled.';

  @override
  String get downloaderErrorUnknown => 'Something went wrong.';
}
