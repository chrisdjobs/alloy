// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Application name
  ///
  /// In en, this message translates to:
  /// **'Alloy'**
  String get appTitle;

  /// Top-level home destination and screen title
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// Top-level discover destination and screen title
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discoverTitle;

  /// Top-level library destination and screen title
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// Library tab that lists every track
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get libraryTracks;

  /// Library tab for playlists; not implemented yet
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get libraryPlaylists;

  /// Library tab for artists; not implemented yet
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get libraryArtists;

  /// Library tab for albums; not implemented yet
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get libraryAlbums;

  /// Opens the sheet with the library sort and row options
  ///
  /// In en, this message translates to:
  /// **'Library options'**
  String get libraryOptions;

  /// Tooltip of the library search button
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Hint of the library search field
  ///
  /// In en, this message translates to:
  /// **'Tracks, albums, artists'**
  String get searchHint;

  /// Empty state of the library search when nothing matches
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noSearchResults;

  /// Section of the search screen with the queries typed before
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get recentSearches;

  /// Action that forgets the recent searches
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get clearHistory;

  /// Section label above the sort chips of the library sheet
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortBy;

  /// Sort chip: track title, A to Z
  ///
  /// In en, this message translates to:
  /// **'A-Z'**
  String get sortTitleAscending;

  /// Sort chip: track title, Z to A
  ///
  /// In en, this message translates to:
  /// **'Z-A'**
  String get sortTitleDescending;

  /// Sort chip: oldest dateAdded first
  ///
  /// In en, this message translates to:
  /// **'Oldest added'**
  String get sortOldestAdded;

  /// Sort chip: album name
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get sortAlbum;

  /// Sort chip: artist name
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get sortArtist;

  /// Sort chip: track length
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get sortDuration;

  /// Sort chip: newest release year first
  ///
  /// In en, this message translates to:
  /// **'Year, newest'**
  String get sortYearNewest;

  /// Sort chip: oldest release year first
  ///
  /// In en, this message translates to:
  /// **'Year, oldest'**
  String get sortYearOldest;

  /// Sort chip: items with the most tracks first
  ///
  /// In en, this message translates to:
  /// **'Most tracks'**
  String get mostTracks;

  /// Sort chip: artists with the most albums first
  ///
  /// In en, this message translates to:
  /// **'Most albums'**
  String get mostAlbums;

  /// Toggle that shows the track length in every library row
  ///
  /// In en, this message translates to:
  /// **'Show duration'**
  String get showDuration;

  /// Section label above the layout chips of the albums and artists sheets
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get libraryView;

  /// View chip: circular covers
  ///
  /// In en, this message translates to:
  /// **'Circles'**
  String get viewCircles;

  /// View chip: rounded square covers
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get viewRounded;

  /// View chip: one row per item
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// View chip: cards with a square cover
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get viewGrid;

  /// Section label above the albums grid column chips
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get libraryColumns;

  /// Section label above the artist grouping chips
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get libraryGroupBy;

  /// Grouping chip: use the artist tag of each track
  ///
  /// In en, this message translates to:
  /// **'Song artist'**
  String get songArtist;

  /// Toggle that hides the row gathering tracks without an artist
  ///
  /// In en, this message translates to:
  /// **'Hide <unknown>'**
  String get hideUnknown;

  /// Toggle that credits each artist of a collaboration on their own
  ///
  /// In en, this message translates to:
  /// **'Split collaborations'**
  String get splitCollaborations;

  /// Section label of the shared library tab switches
  ///
  /// In en, this message translates to:
  /// **'Tabs'**
  String get libraryTabs;

  /// Subtitle of the shared library tab switches
  ///
  /// In en, this message translates to:
  /// **'Show, hide and reorder the library tabs'**
  String get libraryTabsHint;

  /// Disabled library tab placeholder shown in the tabs list
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get genres;

  /// Section label above the library tab size chips
  ///
  /// In en, this message translates to:
  /// **'Tab size'**
  String get libraryTabSize;

  /// Tab size chip: default label size
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get tabSizeLarge;

  /// Tab size chip: one step smaller
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get tabSizeMedium;

  /// Tab size chip: compact labels
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get tabSizeSmall;

  /// Name shown for tracks without an artist credit
  ///
  /// In en, this message translates to:
  /// **'<unknown>'**
  String get unknownArtist;

  /// Settings screen with the look of the app
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// Settings screen with the accent color and the icon pack
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get generalTitle;

  /// Section of the general settings with the accent swatches
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accentColor;

  /// Section of the general settings with the icon pack choices
  ///
  /// In en, this message translates to:
  /// **'Icons'**
  String get iconsSection;

  /// Section of the general settings that picks the launcher icon
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get appIconSection;

  /// Note under the app icon picker about when the launcher refreshes
  ///
  /// In en, this message translates to:
  /// **'The new icon is applied when you leave Alloy.'**
  String get appIconHint;

  /// Name of the default four-bar app icon
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get iconNameDefault;

  /// Name of the cpunk gradient app icon
  ///
  /// In en, this message translates to:
  /// **'cpunk'**
  String get iconNameCpunk;

  /// Chip that picks the app icon as the accent source
  ///
  /// In en, this message translates to:
  /// **'Icon Color'**
  String get accentFromIcon;

  /// Chip that picks the phone's Material You colors as the accent source
  ///
  /// In en, this message translates to:
  /// **'System colors'**
  String get systemColors;

  /// Chip that picks the playing track's cover as the accent source
  ///
  /// In en, this message translates to:
  /// **'Album cover color'**
  String get accentSourceCover;

  /// Note under the accent source chips about their mutual exclusion
  ///
  /// In en, this message translates to:
  /// **'The accent has one source at a time.'**
  String get accentSourceNote;

  /// Hint under the accent source chips when the cover source is selected: explains what the cover accent does and warns that repainting may slow animations
  ///
  /// In en, this message translates to:
  /// **'Uses the main color of the playing track\'s cover as the app\'s accent color. Since the whole app repaints when the song changes, animations may run slower.'**
  String get accentSourceCoverHint;

  /// Section of the general settings with the navigation bar order
  ///
  /// In en, this message translates to:
  /// **'Bottom bar'**
  String get bottomBarSection;

  /// Explanation above the reorderable tab list
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order of the tabs (top = left).'**
  String get bottomBarHint;

  /// Toggle that adds a search button to the bottom bar
  ///
  /// In en, this message translates to:
  /// **'Search in the bar'**
  String get searchInBar;

  /// Explanation under the search-in-the-bar toggle
  ///
  /// In en, this message translates to:
  /// **'A magnifier at the end of the bottom bar: the search opens with the keyboard ready.'**
  String get searchInBarSubtitle;

  /// Section of the general settings that picks the startup destination
  ///
  /// In en, this message translates to:
  /// **'Open Alloy on'**
  String get openAppOn;

  /// Choices of the library section shown when the app opens on Library
  ///
  /// In en, this message translates to:
  /// **'In Library, the tab'**
  String get libraryStartTab;

  /// Section of the general settings that picks the active tab colors
  ///
  /// In en, this message translates to:
  /// **'Active tab pill'**
  String get activeTabPill;

  /// Option that paints the active tab with the app icon gradient
  ///
  /// In en, this message translates to:
  /// **'Your icon\'s colors'**
  String get activeTabPillIconColors;

  /// Option that paints the active tab with the accent color
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get activeTabPillAccent;

  /// Option that paints the active tab with the playing track's cover color
  ///
  /// In en, this message translates to:
  /// **'Cover color'**
  String get activeTabPillCover;

  /// Subtitle of the appearance row; names the active icon pack
  ///
  /// In en, this message translates to:
  /// **'Accent color · {iconPack}'**
  String appearanceSummary(String iconPack);

  /// Subtitle of the home appearance row; counts the sections that show
  ///
  /// In en, this message translates to:
  /// **'{visible} of {total} sections visible'**
  String homeSectionsSummary(int visible, int total);

  /// Subtitle of the widget appearance row; names the shape and background
  ///
  /// In en, this message translates to:
  /// **'{shape} · {background}'**
  String widgetAppearanceSummary(String shape, String background);

  /// Name of the Lucide icon pack
  ///
  /// In en, this message translates to:
  /// **'Lucide'**
  String get iconPackLucide;

  /// Name of the Material icon pack
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get iconPackMaterial;

  /// Appearance section with the Android home-screen widget options
  ///
  /// In en, this message translates to:
  /// **'Widget'**
  String get widgetTitle;

  /// Option chip for a bar shape
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get optionBar;

  /// Background option that blurs the cover
  ///
  /// In en, this message translates to:
  /// **'Blurred cover'**
  String get optionBlurredCover;

  /// Background option that takes the cover's color
  ///
  /// In en, this message translates to:
  /// **'Cover color'**
  String get optionCoverColor;

  /// Background option that paints a dark shade
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get optionDark;

  /// Section header with the shape options of a widget or mini-player
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get shapeSection;

  /// Section header with the background options
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get backgroundSection;

  /// Section header with the style of the play button
  ///
  /// In en, this message translates to:
  /// **'Play button'**
  String get playButtonSection;

  /// Section header with the cover options
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get coverSection;

  /// Section header with the size of the previous and next buttons
  ///
  /// In en, this message translates to:
  /// **'Previous and next'**
  String get previousNext;

  /// Widget shape option drawn as a square
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get widgetShapeSquare;

  /// Widget shape option with the cover on one edge
  ///
  /// In en, this message translates to:
  /// **'Cover at the edge'**
  String get widgetShapeCoverEdge;

  /// Widget background option that is translucent
  ///
  /// In en, this message translates to:
  /// **'Translucent'**
  String get widgetBackgroundTranslucent;

  /// Widget play button option painted white
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get widgetPlayWhite;

  /// Widget play button option painted with the accent
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get widgetPlayAccent;

  /// Explanation under the widget cover toggle
  ///
  /// In en, this message translates to:
  /// **'The song\'s cover in the widget'**
  String get widgetCoverDescription;

  /// Explanation under the widget previous and next toggle
  ///
  /// In en, this message translates to:
  /// **'The previous and next buttons next to play'**
  String get widgetPreviousNextDescription;

  /// Toggle that shows elapsed and total time in the widget
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get widgetTime;

  /// Explanation under the widget time toggle
  ///
  /// In en, this message translates to:
  /// **'Elapsed and total time, ticking while it plays'**
  String get widgetTimeDescription;

  /// Sample track title shown in the widget preview while nothing plays
  ///
  /// In en, this message translates to:
  /// **'Midnight Drive'**
  String get widgetPreviewTitle;

  /// Sample artist shown in the widget preview while nothing plays
  ///
  /// In en, this message translates to:
  /// **'Alloy'**
  String get widgetPreviewArtist;

  /// Explanation next to the widget previews about the responsive sizes
  ///
  /// In en, this message translates to:
  /// **'A low widget keeps the controls in a row; a taller square stacks them. A narrow widget hides previous and next (Android 12+).'**
  String get widgetPreviewHint;

  /// Section of the home appearance with the header options
  ///
  /// In en, this message translates to:
  /// **'Header'**
  String get homeHeaderSection;

  /// Home header option that shows the title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get homeHeaderTitle;

  /// Home header option that shows the logo
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get homeHeaderLogo;

  /// Home header option tinted by the app icon
  ///
  /// In en, this message translates to:
  /// **'Your icon\'s glow'**
  String get homeHeaderIconGlow;

  /// Home header option tinted by the playing track's cover
  ///
  /// In en, this message translates to:
  /// **'Your cover\'s glow'**
  String get homeHeaderCoverGlow;

  /// Explanation above the home section list
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order; switch off what you don\'t want to see.'**
  String get homeSectionsHint;

  /// Home section with the quick access tiles
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get homeSectionQuickAccess;

  /// Home section with the recently played tracks
  ///
  /// In en, this message translates to:
  /// **'Recently played'**
  String get homeSectionRecentlyPlayed;

  /// Settings screen with the language override
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// Card that opens the picker of the language of the whole app
  ///
  /// In en, this message translates to:
  /// **'App Language'**
  String get globalLanguage;

  /// Language option that follows the phone's locale
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get systemLanguage;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Spanish language option, written in Spanish
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// Settings screen with the library folder and its size
  ///
  /// In en, this message translates to:
  /// **'Music and storage'**
  String get musicAndStorageTitle;

  /// Section of the storage settings that lists the library folder
  ///
  /// In en, this message translates to:
  /// **'Music folders'**
  String get musicFolders;

  /// Subtitle of the folder picker row in the storage settings
  ///
  /// In en, this message translates to:
  /// **'Where Alloy looks for your music'**
  String get chooseFolderHint;

  /// Subtitle of the rescan row in the storage settings
  ///
  /// In en, this message translates to:
  /// **'Look for new files in the same folder'**
  String get rescanLibraryHint;

  /// Section of the storage settings that holds the audio downloads folder
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloadFolderSection;

  /// Row that picks where downloaded audio is saved
  ///
  /// In en, this message translates to:
  /// **'Download folder'**
  String get downloadFolderTitle;

  /// Subtitle of the download folder row while the default folder is used
  ///
  /// In en, this message translates to:
  /// **'Downloads/Alloy'**
  String get downloadFolderDefault;

  /// Toast shown when the folder picker fails
  ///
  /// In en, this message translates to:
  /// **'The download folder could not be chosen.'**
  String get downloadFolderPickFailed;

  /// Subtitle of the download folder action in the downloader menu sheet
  ///
  /// In en, this message translates to:
  /// **'Choose where downloaded music is saved'**
  String get downloadFolderSheetHint;

  /// Number of tracks in the library
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tracks} =1{1 track} other{{count} tracks}}'**
  String trackCount(int count);

  /// Number of albums in the library
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No albums} =1{1 album} other{{count} albums}}'**
  String albumCount(int count);

  /// Line under the app name with the size of the library
  ///
  /// In en, this message translates to:
  /// **'{tracks} · {albums}'**
  String libraryStats(String tracks, String albums);

  /// Subtitle of the music and storage row
  ///
  /// In en, this message translates to:
  /// **'{tracks} · {albums} · {size}'**
  String musicStorageSummary(String tracks, String albums, String size);

  /// Label above the total size of the library on the storage settings
  ///
  /// In en, this message translates to:
  /// **'Library size'**
  String get storageLibrarySize;

  /// Free space line of the storage card
  ///
  /// In en, this message translates to:
  /// **'{size} free on the device'**
  String storageFreeSpace(String size);

  /// Section of the storage settings that manages the read-audio permission
  ///
  /// In en, this message translates to:
  /// **'Music access'**
  String get musicAccessSection;

  /// Title of the access card when the audio permission is denied
  ///
  /// In en, this message translates to:
  /// **'Alloy can\'t read your music'**
  String get musicAccessDeniedTitle;

  /// Row shown when the audio permission is granted
  ///
  /// In en, this message translates to:
  /// **'Alloy can read your music'**
  String get musicAccessGranted;

  /// Explanation shown when the audio permission is granted
  ///
  /// In en, this message translates to:
  /// **'Audio access is on. Rescan the folder after adding new files.'**
  String get musicAccessGrantedBody;

  /// Explanation shown when the audio permission is denied
  ///
  /// In en, this message translates to:
  /// **'Turn on audio access so Alloy can read the music stored on this device.'**
  String get musicAccessDeniedBody;

  /// Action that requests the read-audio permission
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get musicAccessAllow;

  /// Action that opens the system settings for a permanently denied permission
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get musicAccessOpenSettings;

  /// Section of the storage settings that scans the whole device
  ///
  /// In en, this message translates to:
  /// **'Device scan'**
  String get deviceScanSection;

  /// Action that scans every audio file of the device
  ///
  /// In en, this message translates to:
  /// **'Scan device'**
  String get scanDevice;

  /// Subtitle of the device scan row
  ///
  /// In en, this message translates to:
  /// **'Finds the music on your phone, skipping non-music folders'**
  String get scanDeviceHint;

  /// Progress of the device scan shown in its row
  ///
  /// In en, this message translates to:
  /// **'Scanning {read} of {found}'**
  String scanDeviceProgress(int read, int found);

  /// Row that manages the folders the device scan skips
  ///
  /// In en, this message translates to:
  /// **'Excluded folders'**
  String get excludedFoldersTitle;

  /// Subtitle of the excluded folders row
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Automatic folders only} =1{1 custom folder} other{{count} custom folders}}'**
  String excludedFoldersSummary(int count);

  /// Explanation at the top of the excluded folders screen
  ///
  /// In en, this message translates to:
  /// **'The device scan skips these folders and any other you add here, by name or path.'**
  String get excludedFoldersBody;

  /// Hint of the field that adds an excluded folder
  ///
  /// In en, this message translates to:
  /// **'Folder name or path'**
  String get excludedFoldersAddHint;

  /// Tooltip of the button that adds an excluded folder
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get excludedFoldersAddAction;

  /// Section of the excluded folders screen with the folders the listener added
  ///
  /// In en, this message translates to:
  /// **'Your folders'**
  String get excludedFoldersCustomSection;

  /// Message shown when the listener has not added excluded folders
  ///
  /// In en, this message translates to:
  /// **'No folders added yet.'**
  String get excludedFoldersEmpty;

  /// Section of the excluded folders screen with the built-in exclusions
  ///
  /// In en, this message translates to:
  /// **'Always skipped'**
  String get excludedFoldersAutomaticSection;

  /// Tooltip of the button that removes an excluded folder
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get excludedFoldersRemove;

  /// Section of the storage settings that lists cleanup options
  ///
  /// In en, this message translates to:
  /// **'Free space'**
  String get storageCleanupSection;

  /// Row that lists tracks that look like the same song
  ///
  /// In en, this message translates to:
  /// **'Duplicates'**
  String get duplicatesTitle;

  /// Subtitle of the duplicates row
  ///
  /// In en, this message translates to:
  /// **'The same song more than once'**
  String get duplicatesSubtitle;

  /// Count and wasted size of the duplicate tracks
  ///
  /// In en, this message translates to:
  /// **'{count} · {size}'**
  String duplicatesSummary(int count, String size);

  /// Shown when the library has no duplicate tracks
  ///
  /// In en, this message translates to:
  /// **'No duplicates found'**
  String get duplicatesEmpty;

  /// Number of copies of the same song in a duplicate group
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 copy} other{{count} copies}}'**
  String duplicatesCopies(int count);

  /// Unmarks every copy of a duplicate group
  ///
  /// In en, this message translates to:
  /// **'Don\'t delete'**
  String get duplicatesKeep;

  /// Marks the first copy of an unselected duplicate group again
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get duplicatesInclude;

  /// Button that deletes the selected duplicate copies
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 copy} other{Delete {count} copies}} · {size}'**
  String duplicatesDeleteCopies(int count, String size);

  /// Title of the confirmation dialog before deleting duplicate files
  ///
  /// In en, this message translates to:
  /// **'Delete copies?'**
  String get duplicatesDeleteTitle;

  /// Confirmation text before deleting duplicate files
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 file ({size}) from this device? This cannot be undone.} other{Delete {count} files ({size}) from this device? This cannot be undone.}}'**
  String duplicatesDeleteConfirm(int count, String size);

  /// Note on the duplicates screen about versions that are not duplicates
  ///
  /// In en, this message translates to:
  /// **'Different versions («Live», «Remix», «Acoustic»...) don\'t count as duplicates.'**
  String get duplicatesVersionsNote;

  /// Note on the duplicates screen explaining that lists, favorites and play history move to the surviving copy
  ///
  /// In en, this message translates to:
  /// **'Playlists, favorites and play history move to the copy you keep.'**
  String get duplicatesKeptNote;

  /// Row that lists tracks with no counted play
  ///
  /// In en, this message translates to:
  /// **'Not listened to'**
  String get notListenedTitle;

  /// Subtitle of the not listened to row
  ///
  /// In en, this message translates to:
  /// **'The ones you pass on or never finish'**
  String get notListenedSubtitle;

  /// Count and size of the tracks never played
  ///
  /// In en, this message translates to:
  /// **'{count} · {size}'**
  String notListenedSummary(int count, String size);

  /// Shown when every track has at least one play
  ///
  /// In en, this message translates to:
  /// **'Every track has been played'**
  String get notListenedEmpty;

  /// Not listened to tab with every track in the library
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String notListenedTabAll(int count);

  /// Not listened to tab with the tracks played at least once
  ///
  /// In en, this message translates to:
  /// **'Passed {count}'**
  String notListenedTabPassed(int count);

  /// Not listened to tab with the tracks that never counted a play
  ///
  /// In en, this message translates to:
  /// **'Unfinished {count}'**
  String notListenedTabUnfinished(int count);

  /// Explanation at the top of the not listened to screen
  ///
  /// In en, this message translates to:
  /// **'Tracks sitting on this device that you don\'t listen to. The biggest first.'**
  String get notListenedDescription;

  /// Badge on a track that never counted a play
  ///
  /// In en, this message translates to:
  /// **'You never finished it'**
  String get notListenedBadge;

  /// Line under a track with the month and year it was added
  ///
  /// In en, this message translates to:
  /// **'added {date}'**
  String notListenedAddedOn(String date);

  /// Button that deletes the selected tracks
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 track} other{Delete {count} tracks}} · {size}'**
  String notListenedDelete(int count, String size);

  /// Title of the confirmation dialog before deleting tracks
  ///
  /// In en, this message translates to:
  /// **'Delete tracks?'**
  String get notListenedDeleteTitle;

  /// Confirmation text before deleting tracks
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 track ({size}) from this device? This cannot be undone.} other{Delete {count} tracks ({size}) from this device? This cannot be undone.}}'**
  String notListenedDeleteConfirm(int count, String size);

  /// Empty state of the All tab on the not listened to screen
  ///
  /// In en, this message translates to:
  /// **'No tracks'**
  String get notListenedEmptyAll;

  /// Empty state of the Passed tab on the not listened to screen
  ///
  /// In en, this message translates to:
  /// **'No tracks passed yet'**
  String get notListenedEmptyPassed;

  /// Empty state of the Unfinished tab on the not listened to screen
  ///
  /// In en, this message translates to:
  /// **'Nothing left unfinished'**
  String get notListenedEmptyUnfinished;

  /// Label of the settings hub destination in the navigation bar
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get meTitle;

  /// Top-level settings destination and screen title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings hub group with the app look, sound and language
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesSection;

  /// Settings hub group with the music source and the profile backup
  ///
  /// In en, this message translates to:
  /// **'Library and data'**
  String get libraryDataSection;

  /// Settings hub group with updates, privacy and the about screen
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get appSection;

  /// Settings screen with the privacy statement
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyTitle;

  /// Subtitle of the privacy row in the settings hub
  ///
  /// In en, this message translates to:
  /// **'No accounts or telemetry. Everything stays on this device.'**
  String get privacySummary;

  /// Section of the privacy screen about the data kept on the device
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get privacyDataSection;

  /// Privacy statement: everything is stored locally
  ///
  /// In en, this message translates to:
  /// **'Alloy has no accounts, no telemetry and no tracking. Your library, playlists and settings live only on this device.'**
  String get privacyLocalBody;

  /// Privacy statement: the app does not send data anywhere
  ///
  /// In en, this message translates to:
  /// **'The app works fully offline. Nothing is uploaded and there are no analytics services.'**
  String get privacyOfflineBody;

  /// Section of the privacy screen with the bundled software licenses
  ///
  /// In en, this message translates to:
  /// **'Open source'**
  String get privacyLicensesSection;

  /// Row that opens the licenses page with the fonts and other bundled software
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get openSourceLicenses;

  /// Subtitle of the open source licenses row
  ///
  /// In en, this message translates to:
  /// **'Fonts and other bundled software'**
  String get openSourceLicensesHint;

  /// Settings screen with the playback and equalizer options
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audioTitle;

  /// Title of the dialog and tooltip of the button that picks where the sound comes out
  ///
  /// In en, this message translates to:
  /// **'Audio output'**
  String get audioOutputTitle;

  /// Note at the top of the audio output dialog when only the system can change the route
  ///
  /// In en, this message translates to:
  /// **'Android decides the route. This shows the output in use.'**
  String get audioOutputSystemHint;

  /// Button of the audio output dialog that opens the system sound settings
  ///
  /// In en, this message translates to:
  /// **'Open sound settings'**
  String get audioOutputSystemSettings;

  /// Message of the audio output dialog when no output can be listed
  ///
  /// In en, this message translates to:
  /// **'No audio outputs available.'**
  String get audioOutputEmpty;

  /// Audio output that follows whatever the system picks
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get audioOutputAutomatic;

  /// Audio output that is the device's own speaker
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get audioOutputThisDevice;

  /// Audio output that is wired headphones without a product name
  ///
  /// In en, this message translates to:
  /// **'Headphones'**
  String get audioOutputHeadphones;

  /// Audio output that is a Bluetooth device without a product name
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get audioOutputBluetooth;

  /// Audio output that is a USB device without a product name
  ///
  /// In en, this message translates to:
  /// **'USB'**
  String get audioOutputUsb;

  /// Audio output of an unknown kind without a name
  ///
  /// In en, this message translates to:
  /// **'Other output'**
  String get audioOutputOther;

  /// Toast shown when switching the audio output fails
  ///
  /// In en, this message translates to:
  /// **'Could not change the audio output'**
  String get audioOutputFailed;

  /// Toast shown when the system sound settings cannot open
  ///
  /// In en, this message translates to:
  /// **'Could not open the sound settings'**
  String get audioOutputSettingsFailed;

  /// Audio settings section that leads to the equalizer
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get equalizerSection;

  /// Section of the equalizer screen with the preset chips
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get equalizerPresetsSection;

  /// Section of the equalizer screen with the band sliders
  ///
  /// In en, this message translates to:
  /// **'Bands'**
  String get equalizerBandsSection;

  /// Toggle that enables or bypasses the equalizer
  ///
  /// In en, this message translates to:
  /// **'Equalizer on'**
  String get equalizerEnabledTitle;

  /// Subtitle of the equalizer toggle
  ///
  /// In en, this message translates to:
  /// **'Applies the curve to the output.'**
  String get equalizerEnabledDescription;

  /// Action that flattens the equalizer bands
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get equalizerReset;

  /// Equalizer preset name
  ///
  /// In en, this message translates to:
  /// **'Bass boost'**
  String get equalizerPresetBassBoost;

  /// Equalizer preset name
  ///
  /// In en, this message translates to:
  /// **'Treble boost'**
  String get equalizerPresetTrebleBoost;

  /// Equalizer preset name
  ///
  /// In en, this message translates to:
  /// **'Dance'**
  String get equalizerPresetDance;

  /// Equalizer preset name
  ///
  /// In en, this message translates to:
  /// **'Classical'**
  String get equalizerPresetClassical;

  /// Equalizer preset name
  ///
  /// In en, this message translates to:
  /// **'Rock'**
  String get equalizerPresetRock;

  /// Equalizer preset name
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get equalizerPresetPop;

  /// Equalizer preset name
  ///
  /// In en, this message translates to:
  /// **'Jazz'**
  String get equalizerPresetJazz;

  /// Equalizer preset name for the neutral curve
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get equalizerPresetFlat;

  /// Equalizer preset name shown once a band is moved
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get equalizerPresetCustom;

  /// Note above the audio settings that are not built yet
  ///
  /// In en, this message translates to:
  /// **'The playback options below are designed, but they are not wired to the player yet.'**
  String get audioPendingHint;

  /// Audio section with the playback speed; not built yet
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get audioSpeedSection;

  /// Caption of the speed section
  ///
  /// In en, this message translates to:
  /// **'Voices keep their pitch'**
  String get audioSpeedHint;

  /// Audio section with the playback pitch; not built yet
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get audioPitchSection;

  /// Subtitle of the pitch section
  ///
  /// In en, this message translates to:
  /// **'Changes the key, not the speed: play along in another tuning.'**
  String get audioPitchDescription;

  /// Audio section with the crossfade toggle; not built yet
  ///
  /// In en, this message translates to:
  /// **'Crossfade'**
  String get audioCrossfadeSection;

  /// Subtitle of the crossfade section
  ///
  /// In en, this message translates to:
  /// **'The end of a song blends into the start of the next one.'**
  String get audioCrossfadeDescription;

  /// Settings screen with the app version and credits; not built yet
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// One-line description of the app on the About screen
  ///
  /// In en, this message translates to:
  /// **'Alloy is your local music player. It plays the tracks you already own, stored on this device, with no accounts and nothing leaving it.'**
  String get aboutDescription;

  /// Label before the app version on the About screen
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get versionLabel;

  /// Caption of a destination that is designed but not built yet
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// Playback action
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// Playback action
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Action that opens the folder picker
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get chooseFolder;

  /// Library scan in progress
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get scanning;

  /// Empty library state
  ///
  /// In en, this message translates to:
  /// **'No tracks found'**
  String get noTracksFound;

  /// Generic error title
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// Title of the friendly screen that replaces Flutter's red error screen
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorTitle;

  /// Body of the friendly error screen; explains that a restart is safe
  ///
  /// In en, this message translates to:
  /// **'Alloy hit an unexpected problem. Restart the app to keep listening.'**
  String get errorMessage;

  /// Button that relaunches the app from the friendly error screen
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get errorRestart;

  /// Toggles the technical error details; debug builds only
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get errorDetails;

  /// Playback action that skips to the next track
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// Action that tries the failed operation again
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Closes the full-screen player
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Now-playing action that shares the current track
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// Now-playing action that opens the playback queue
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queue;

  /// Empty state of the playback queue sheet
  ///
  /// In en, this message translates to:
  /// **'The queue is empty'**
  String get queueEmpty;

  /// Playback action that goes back to the previous track
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// Overflow action that stops playback and clears the player
  ///
  /// In en, this message translates to:
  /// **'Stop playback'**
  String get stopPlayback;

  /// Opens the menu with secondary player actions
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// Now-playing menu action that picks when playback stops
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimer;

  /// Sleep timer option that stops playback when the current track ends
  ///
  /// In en, this message translates to:
  /// **'At the end of this track'**
  String get sleepTimerEndOfTrack;

  /// Label of the sleep timer custom duration slider
  ///
  /// In en, this message translates to:
  /// **'Custom time'**
  String get sleepTimerCustom;

  /// Minutes used by the sleep timer presets and its apply button
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String sleepTimerMinutes(int count);

  /// Title of the full-screen player
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying;

  /// Tooltip for the shuffle toggle
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// Tooltip for the repeat mode toggle
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// Repeat mode that loops the current track
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get repeatOne;

  /// Repeat mode that stops after the queue
  ///
  /// In en, this message translates to:
  /// **'Repeat off'**
  String get repeatOff;

  /// Queue action that inserts the track after the current one
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get playNext;

  /// Queue action that appends the track to the end
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get addToQueue;

  /// Position of the current track inside the queue
  ///
  /// In en, this message translates to:
  /// **'{position} of {total}'**
  String queuePosition(int position, int total);

  /// Technical line under the seek bar of the now-playing screen
  ///
  /// In en, this message translates to:
  /// **'{sampleRate} kHz · {bitrate} kbps · {format}'**
  String audioQuality(String sampleRate, String bitrate, String format);

  /// Library action that plays the whole library in random order
  ///
  /// In en, this message translates to:
  /// **'Shuffle all'**
  String get shuffleAll;

  /// Home shortcut and screen title for the favorited tracks
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// Tooltip for the action that scans the last folder again
  ///
  /// In en, this message translates to:
  /// **'Rescan library'**
  String get rescanLibrary;

  /// Home section and shortcut for the newest tracks
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get recentlyAdded;

  /// Home shortcut and screen title for the most played tracks
  ///
  /// In en, this message translates to:
  /// **'Top played'**
  String get topPlayed;

  /// Empty state of the top played screen
  ///
  /// In en, this message translates to:
  /// **'No tracks played yet'**
  String get topPlayedEmpty;

  /// Discover action that goes to the previous track
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get discoverBack;

  /// Discover action that skips the current card
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get discoverPass;

  /// Discover action that marks the current track as favorite, or removes it when already saved
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get discoverSave;

  /// Discover action that plays the whole track instead of the 30 second preview
  ///
  /// In en, this message translates to:
  /// **'Dive in'**
  String get discoverDiveIn;

  /// Discover filter for tracks added in the last 30 days
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get discoverNew;

  /// Discover filter for tracks without plays in the last six months
  ///
  /// In en, this message translates to:
  /// **'Forgotten'**
  String get discoverForgotten;

  /// Discover filter for tracks skipped around two months ago and never played since
  ///
  /// In en, this message translates to:
  /// **'Second go'**
  String get discoverSecondGo;

  /// Empty state of the Discover deck when the selected filter has no tracks
  ///
  /// In en, this message translates to:
  /// **'No tracks in this filter'**
  String get discoverEmptyFilter;

  /// Discover setting that starts the preview as soon as the screen opens
  ///
  /// In en, this message translates to:
  /// **'Play on opening'**
  String get discoverPlayOnOpening;

  /// Explanation under the play-on-opening switch
  ///
  /// In en, this message translates to:
  /// **'Previews start as soon as you open Discover. Off: they wait for play.'**
  String get discoverPlayOnOpeningSubtitle;

  /// Discover setting that restores the previous queue when leaving the screen
  ///
  /// In en, this message translates to:
  /// **'Back to your music on leaving'**
  String get discoverBackToMusicOnLeaving;

  /// Explanation under the back-to-your-music switch
  ///
  /// In en, this message translates to:
  /// **'Your queue comes back where it was when you leave Discover. Off: what Discover was playing keeps playing.'**
  String get discoverBackToMusicOnLeavingSubtitle;

  /// Home section with generated track mixes
  ///
  /// In en, this message translates to:
  /// **'Mixes for you'**
  String get mixesForYou;

  /// Name of the mix built from the tracks played most right now
  ///
  /// In en, this message translates to:
  /// **'Your rotation'**
  String get mixOnRotationTitle;

  /// Description of the rotation mix
  ///
  /// In en, this message translates to:
  /// **'What you keep coming back to'**
  String get mixOnRotationSubtitle;

  /// Name of the mix built from less played library tracks
  ///
  /// In en, this message translates to:
  /// **'Deep cuts'**
  String get mixDeepCutsTitle;

  /// Description of the deep cuts mix
  ///
  /// In en, this message translates to:
  /// **'Hidden gems from your library'**
  String get mixDeepCutsSubtitle;

  /// Home section that ranks the tracks with the most plays
  ///
  /// In en, this message translates to:
  /// **'Most played'**
  String get mostPlayed;

  /// Statistics window of the last seven days
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// Statistics window of the last thirty days
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// Number of plays of a track inside the selected window
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No plays} =1{1 play} other{{count} plays}}'**
  String playCount(int count);

  /// Expands the most played ranking to the whole list
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// Collapses the most played ranking back to the first entries
  ///
  /// In en, this message translates to:
  /// **'See less'**
  String get seeLess;

  /// Home section with the daily plays bar chart
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// Home section with the library totals
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// Activity label for the listening time of today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Activity label for the listening time of the last seven days
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// Activity label for the consecutive listening days
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streak;

  /// Number of consecutive listening days
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{0 days} =1{1 day} other{{days} days}}'**
  String dayCount(int days);

  /// Listening time with hours and minutes, such as 1 h 07 min
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, String minutes);

  /// Label of the total listening length in the statistics card
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get totalLength;

  /// Listening length with minutes, used below one hour
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// Listening length in whole hours, such as 26 h
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// Lyrics of the current track: statistics row and player action
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyrics;

  /// Tracks with time-synced lyrics
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get lyricsSynced;

  /// Tracks with plain-text lyrics
  ///
  /// In en, this message translates to:
  /// **'Text only'**
  String get lyricsTextOnly;

  /// Tracks without lyrics
  ///
  /// In en, this message translates to:
  /// **'No lyrics'**
  String get lyricsNone;

  /// Count and share of one lyrics kind, such as 27 · 6%
  ///
  /// In en, this message translates to:
  /// **'{count} · {percent}%'**
  String lyricsStat(int count, int percent);

  /// Empty state of the player lyrics view
  ///
  /// In en, this message translates to:
  /// **'No lyrics for this song'**
  String get lyricsNotFound;

  /// Lyrics empty state action to enter lyrics manually
  ///
  /// In en, this message translates to:
  /// **'Write or paste'**
  String get writeOrPaste;

  /// Lyrics empty state action to import an LRC file
  ///
  /// In en, this message translates to:
  /// **'Import .lrc'**
  String get importLrc;

  /// Lyrics empty state action to mark the track as instrumental
  ///
  /// In en, this message translates to:
  /// **'It\'s instrumental'**
  String get itsInstrumental;

  /// Title of the lyrics options bottom sheet
  ///
  /// In en, this message translates to:
  /// **'Lyrics options'**
  String get lyricsOptions;

  /// Lyrics option that enables the online synced search
  ///
  /// In en, this message translates to:
  /// **'Search synced lyrics by default'**
  String get searchSyncedLyrics;

  /// Explains the synced lyrics option
  ///
  /// In en, this message translates to:
  /// **'When off, only the lyrics stored in the file metadata are used.'**
  String get searchSyncedLyricsDescription;

  /// Lyrics option that translates the lines to the app language
  ///
  /// In en, this message translates to:
  /// **'Translate to your language automatically'**
  String get translateLyrics;

  /// Explains the translation option
  ///
  /// In en, this message translates to:
  /// **'The translation appears under each line with Google Translate.'**
  String get translateLyricsDescription;

  /// Settings section that configures the lyrics translation
  ///
  /// In en, this message translates to:
  /// **'Lyrics translation'**
  String get lyricsTranslationSection;

  /// Toggle that translates the lyrics when the view opens
  ///
  /// In en, this message translates to:
  /// **'Auto-translate lyrics'**
  String get autoTranslateLyrics;

  /// Explanation under the auto-translate lyrics toggle
  ///
  /// In en, this message translates to:
  /// **'Shows a translation under each line when the lyrics view opens.'**
  String get autoTranslateLyricsSubtitle;

  /// Row that picks the language the lyrics are translated into
  ///
  /// In en, this message translates to:
  /// **'Translation language'**
  String get translationLanguage;

  /// Error shown when the lyrics translation could not be fetched
  ///
  /// In en, this message translates to:
  /// **'Translation unavailable'**
  String get translationUnavailable;

  /// Progress label shown while the lyrics are translated
  ///
  /// In en, this message translates to:
  /// **'Translating…'**
  String get translatingLyrics;

  /// Generic name of one playlist
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get playlist;

  /// Empty state of the library playlists tab
  ///
  /// In en, this message translates to:
  /// **'Your playlists appear here'**
  String get playlistsEmpty;

  /// Dialog title and action that creates a playlist
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get createPlaylist;

  /// Dialog title and action that renames a playlist
  ///
  /// In en, this message translates to:
  /// **'Rename playlist'**
  String get renamePlaylist;

  /// Label and hint of the playlist name field
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistName;

  /// Action that deletes a playlist
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get deletePlaylist;

  /// Confirmation shown before deleting a playlist
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? Its tracks stay in your library.'**
  String deletePlaylistConfirm(String name);

  /// Confirms the playlist dialog
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Closes the playlist dialog without changes
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Confirms the deletion of a playlist
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Empty state of a playlist detail
  ///
  /// In en, this message translates to:
  /// **'This playlist is empty'**
  String get playlistEmpty;

  /// Sheet title and action that adds a track to playlists
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get addToPlaylist;

  /// Hint of the field that creates a playlist from the add sheet
  ///
  /// In en, this message translates to:
  /// **'New playlist name'**
  String get newPlaylistName;

  /// Toggle that marks a track as favorite
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favorite;

  /// Toggle that unmarks a favorite track
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get unfavorite;

  /// Track menu action that opens the album detail
  ///
  /// In en, this message translates to:
  /// **'View album'**
  String get viewAlbum;

  /// Track menu action that opens the artist detail
  ///
  /// In en, this message translates to:
  /// **'View artist'**
  String get viewArtist;

  /// Track menu action that shares the track
  ///
  /// In en, this message translates to:
  /// **'Share song'**
  String get shareSong;

  /// Share card template with the cover, title and artist
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get shareCardCover;

  /// Share card template with the cover, track details and audio quality
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get shareCardDetails;

  /// Share card template with the chosen lyric lines
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get shareCardLyrics;

  /// Share format with a 9:16 vertical card
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get shareFormatStory;

  /// Share format with a 1:1 square card
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get shareFormatSquare;

  /// Toggle that attaches the chosen audio segment to the share
  ///
  /// In en, this message translates to:
  /// **'With audio'**
  String get shareWithAudio;

  /// Opens the sheet that chooses the lyric lines of the card
  ///
  /// In en, this message translates to:
  /// **'Pick lines'**
  String get sharePickLines;

  /// Explanation at the top of the pick lines sheet
  ///
  /// In en, this message translates to:
  /// **'Tap the first line, then the last one.'**
  String get sharePickLinesHint;

  /// Confirms the lyric lines chosen in the sheet
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get shareDone;

  /// Label above the start time of the shared audio segment
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get shareStarts;

  /// Label above the end time of the shared audio segment
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get shareEnds;

  /// Audio segment length preset, such as 10 s
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String shareSeconds(int seconds);

  /// Length of the chosen audio segment against the preset cap
  ///
  /// In en, this message translates to:
  /// **'{seconds} s of {total}'**
  String shareSegmentSummary(int seconds, int total);

  /// Explanation under the audio segment waveform
  ///
  /// In en, this message translates to:
  /// **'Drag the selection to move it; drag its ends to trim it.'**
  String get shareSegmentHint;

  /// Plays the chosen audio segment before sharing
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get sharePreview;

  /// Stops the audio segment preview
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get shareStopPreview;

  /// Snackbar shown when the chosen audio segment cannot be played
  ///
  /// In en, this message translates to:
  /// **'Could not play this segment'**
  String get sharePreviewUnavailable;

  /// Number of lyric lines inside the shared segment
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No lines} =1{1 line} other{{count} lines}}'**
  String shareLinesCount(int count);

  /// Explains how tapping lyric lines changes the audio segment
  ///
  /// In en, this message translates to:
  /// **'Or tap lines: outside the stretch they extend it; on an end, they shorten it.'**
  String get shareLineHint;

  /// Share action that copies the track and lyrics as text
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get shareCopyText;

  /// Confirmation after copying the share text
  ///
  /// In en, this message translates to:
  /// **'Text copied'**
  String get shareCopied;

  /// Confirmation after saving the share files
  ///
  /// In en, this message translates to:
  /// **'Files saved'**
  String get shareSaved;

  /// Confirmation with the location of a saved share file
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String shareSavedTo(String path);

  /// Error shown when the share files cannot be saved
  ///
  /// In en, this message translates to:
  /// **'Could not save the share files'**
  String get shareSaveFailed;

  /// Error shown when the share sheet cannot open
  ///
  /// In en, this message translates to:
  /// **'Could not share'**
  String get shareShareFailed;

  /// Shown while the share image and audio are built
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get sharePreparing;

  /// Empty state of the pick lines sheet
  ///
  /// In en, this message translates to:
  /// **'No lyrics to pick'**
  String get shareNoLyrics;

  /// Shown when the track cannot provide an audio segment
  ///
  /// In en, this message translates to:
  /// **'This track has no audio to share'**
  String get shareNoAudio;

  /// Tagline of the details share card
  ///
  /// In en, this message translates to:
  /// **'Just found it'**
  String get shareJustFound;

  /// Tooltip of the button that moves the segment start back
  ///
  /// In en, this message translates to:
  /// **'One second earlier'**
  String get shareEarlier;

  /// Tooltip of the button that moves the segment end forward
  ///
  /// In en, this message translates to:
  /// **'One second later'**
  String get shareLater;

  /// Share card style with a vivid cover-derived gradient
  ///
  /// In en, this message translates to:
  /// **'Vivid'**
  String get shareStyleVivid;

  /// Share card style with a desaturated gradient
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get shareStyleMuted;

  /// Share card style with a near-black background
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get shareStyleDark;

  /// Share card style with a deep indigo gradient
  ///
  /// In en, this message translates to:
  /// **'Dusk'**
  String get shareStyleDusk;

  /// Opens the folder of a saved share image
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get shareOpen;

  /// Title of the screen that edits the metadata of a track
  ///
  /// In en, this message translates to:
  /// **'Edit track'**
  String get editTrack;

  /// Label of the title field of the track editor
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get trackTitle;

  /// Label of the artist field of the track editor
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get trackArtist;

  /// Label of the album field of the track editor
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get trackAlbum;

  /// Label of the album artist field of the track editor
  ///
  /// In en, this message translates to:
  /// **'Album artist'**
  String get trackAlbumArtist;

  /// Label of the genre field of the track editor
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get trackGenre;

  /// Label of the release year field of the track editor
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get trackYear;

  /// Label of the track field, written as number/total
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get trackNumber;

  /// Label of the disc number field of the track editor
  ///
  /// In en, this message translates to:
  /// **'Disc'**
  String get trackDisc;

  /// Title of the cover row of the track editor
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get trackCover;

  /// Explains that a picked cover stays in the app and never rewrites the file
  ///
  /// In en, this message translates to:
  /// **'Only this song; kept in Alloy, the file isn\'t changed.'**
  String get trackCoverHint;

  /// Action that picks a new cover for the track
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get trackCoverChange;

  /// Track menu action that shows the technical details of the track
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// Label of the file name row of the track details dialog
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get detailFile;

  /// Label of the folder row of the track details dialog
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get detailFolder;

  /// Label of the audio format row of the track details dialog
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get detailFormat;

  /// Label of the file size row of the track details dialog
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get detailSize;

  /// Label of the duration row of the track details dialog
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get detailLength;

  /// Label of the date added row of the track details dialog
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get detailAdded;

  /// Label of the play count row of the track details dialog
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get detailPlayed;

  /// Play count shown for a track that was never played
  ///
  /// In en, this message translates to:
  /// **'Never yet'**
  String get detailNever;

  /// Track menu action that sets the track as the phone ringtone
  ///
  /// In en, this message translates to:
  /// **'Use as ringtone'**
  String get useAsRingtone;

  /// Track menu action that hides the track from the library
  ///
  /// In en, this message translates to:
  /// **'Hide from Library'**
  String get hideFromLibrary;

  /// Track menu action that hides the track from the statistics
  ///
  /// In en, this message translates to:
  /// **'Hide from statistics'**
  String get hideFromStatistics;

  /// Confirmation after the track becomes the system ringtone
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is now your ringtone.'**
  String ringtoneApplied(String title);

  /// Notice after sending the user to grant the WRITE_SETTINGS capability
  ///
  /// In en, this message translates to:
  /// **'Allow Alloy to change system settings, then choose the track again.'**
  String get ringtonePermissionRequired;

  /// Notice when the host cannot change the system ringtone
  ///
  /// In en, this message translates to:
  /// **'Changing the ringtone is only available on Android 10 and later.'**
  String get ringtoneUnsupported;

  /// Confirmation after hiding a track from the library browse
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is hidden from the library.'**
  String trackHiddenFromLibrary(String title);

  /// Confirmation after showing a hidden track in the library browse
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is back in the library.'**
  String trackShownInLibrary(String title);

  /// Confirmation after hiding a track from the statistics
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is hidden from the statistics.'**
  String trackHiddenFromStatistics(String title);

  /// Confirmation after showing a hidden track in the statistics
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is back in the statistics.'**
  String trackShownInStatistics(String title);

  /// Track menu action that deletes the file from the device
  ///
  /// In en, this message translates to:
  /// **'Delete from phone'**
  String get deleteFromPhone;

  /// Confirmation of the track menu action that deletes the file
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\" from this device? This cannot be undone.'**
  String deleteFromPhoneConfirm(String title);

  /// Menu action that keeps an item on top of its library section
  ///
  /// In en, this message translates to:
  /// **'Pin on top'**
  String get pinOnTop;

  /// Artist menu action that opens the artist editor
  ///
  /// In en, this message translates to:
  /// **'Edit artist'**
  String get editArtist;

  /// Album menu action that opens the album editor
  ///
  /// In en, this message translates to:
  /// **'Edit album'**
  String get editAlbum;

  /// Menu action that marks an item in the selection mode
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// Selection action that marks every item of the current section
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// Number of items marked in the selection mode
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String selectedCount(int count);

  /// Selection action that marks every item of the current section; short so it fits the header
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// Confirmation before deleting every track of an artist
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete the track of \"{name}\" from this device? This cannot be undone.} other{Delete all {count} tracks of \"{name}\" from this device? This cannot be undone.}}'**
  String deleteArtistConfirm(int count, String name);

  /// Confirmation before deleting every track of an album
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete the track of \"{title}\" from this device? This cannot be undone.} other{Delete all {count} tracks of \"{title}\" from this device? This cannot be undone.}}'**
  String deleteAlbumConfirm(int count, String title);

  /// Confirmation before deleting the tracks marked in the selection mode
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete this track from this device? This cannot be undone.} other{Delete these {count} tracks from this device? This cannot be undone.}}'**
  String deleteSelectionConfirm(int count);

  /// Leaves the onboarding from the intermediate screens
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// Moves to the next onboarding screen
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// Title of the first onboarding screen
  ///
  /// In en, this message translates to:
  /// **'Welcome to Alloy'**
  String get onboardingWelcomeTitle;

  /// Promise of the first onboarding screen
  ///
  /// In en, this message translates to:
  /// **'Your music, the way you stored it. No accounts, no ads, and nothing leaves this device.'**
  String get onboardingWelcomeBody;

  /// Starts the onboarding
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingWelcomeAction;

  /// Title of the tips screen
  ///
  /// In en, this message translates to:
  /// **'Before you press play'**
  String get onboardingTipsTitle;

  /// Introduction of the tips screen
  ///
  /// In en, this message translates to:
  /// **'A few gestures that make the player feel like yours.'**
  String get onboardingTipsBody;

  /// Tip about the playback queue
  ///
  /// In en, this message translates to:
  /// **'The queue is a tap away'**
  String get onboardingTipQueueTitle;

  /// Explains the playback queue
  ///
  /// In en, this message translates to:
  /// **'Open it from the player to see what comes next and jump straight to any track.'**
  String get onboardingTipQueueBody;

  /// Tip about the Discover screen
  ///
  /// In en, this message translates to:
  /// **'Rediscover your library'**
  String get onboardingTipDiscoverTitle;

  /// Explains the Discover preview
  ///
  /// In en, this message translates to:
  /// **'Discover plays 30 seconds from the middle of each song, so old favorites come back without the intro.'**
  String get onboardingTipDiscoverBody;

  /// Tip about synced lyrics
  ///
  /// In en, this message translates to:
  /// **'Lyrics that follow'**
  String get onboardingTipLyricsTitle;

  /// Explains where the lyrics come from
  ///
  /// In en, this message translates to:
  /// **'When a file carries lyrics they scroll in time. When it doesn\'t, Alloy looks them up while the song plays.'**
  String get onboardingTipLyricsBody;

  /// Tip about the mini-player
  ///
  /// In en, this message translates to:
  /// **'The mini-player stays close'**
  String get onboardingTipMiniPlayerTitle;

  /// Explains how to open and close the player
  ///
  /// In en, this message translates to:
  /// **'Tap it to open the full player; swipe down to return to what you were doing.'**
  String get onboardingTipMiniPlayerBody;

  /// Title of the accent color screen
  ///
  /// In en, this message translates to:
  /// **'Make it yours'**
  String get onboardingAccentTitle;

  /// Introduction of the accent color screen
  ///
  /// In en, this message translates to:
  /// **'Pick the color of buttons and highlights. You can change it anytime in Appearance.'**
  String get onboardingAccentBody;

  /// Title of the notifications permission screen
  ///
  /// In en, this message translates to:
  /// **'Controls within reach'**
  String get onboardingNotificationsTitle;

  /// Explains why the app asks for notifications
  ///
  /// In en, this message translates to:
  /// **'Allow notifications to pause, skip and go back from the lock screen and the notification shade.'**
  String get onboardingNotificationsBody;

  /// Requests the notification permission
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get onboardingNotificationsAllow;

  /// Skips the notification permission request
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get onboardingNotificationsNotNow;

  /// Shown after the notification permission is denied
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. You can turn them on later in the system settings; playback still works without them.'**
  String get onboardingNotificationsDenied;

  /// Opens the app settings when the notification permission can no longer be asked for
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get onboardingNotificationsOpenSettings;

  /// Title of the music folder screen
  ///
  /// In en, this message translates to:
  /// **'Your library starts here'**
  String get onboardingMusicTitle;

  /// Explains how the library is built
  ///
  /// In en, this message translates to:
  /// **'Alloy builds your library from your audio files. On Android it scans the whole device, skipping folders that are not music, like WhatsApp and voice recordings; on other platforms, choose the folder with your music.'**
  String get onboardingMusicBody;

  /// Opens the folder picker
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get onboardingMusicChoose;

  /// Shown while the music is scanned
  ///
  /// In en, this message translates to:
  /// **'Looking for music…'**
  String get onboardingMusicScanning;

  /// Tracks found while choosing the music folder
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tracks yet} =1{1 track ready} other{{count} tracks ready}}'**
  String onboardingMusicReady(int count);

  /// Opens the folder picker again once a library was found
  ///
  /// In en, this message translates to:
  /// **'Change folder'**
  String get onboardingMusicChange;

  /// Leaves the library empty and finishes the music step
  ///
  /// In en, this message translates to:
  /// **'Continue without music'**
  String get onboardingMusicSkipForNow;

  /// Shown when the read-audio permission is denied
  ///
  /// In en, this message translates to:
  /// **'Alloy can\'t read your files without that permission. You can try again or continue with an empty library.'**
  String get onboardingMusicPermissionDenied;

  /// Shown when the folder scan fails
  ///
  /// In en, this message translates to:
  /// **'That folder couldn\'t be read. Try another one or continue with an empty library.'**
  String get onboardingMusicError;

  /// Retries the failed folder scan
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get onboardingRetry;

  /// Title of the last onboarding screen
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get onboardingDoneTitle;

  /// Closing line of the onboarding
  ///
  /// In en, this message translates to:
  /// **'Press play. Your library is one tap away.'**
  String get onboardingDoneBody;

  /// Leaves the onboarding and opens Home
  ///
  /// In en, this message translates to:
  /// **'Let\'s go'**
  String get onboardingDoneAction;

  /// Settings row and screen title for exporting and importing the profile
  ///
  /// In en, this message translates to:
  /// **'Profile backup'**
  String get profileBackupTitle;

  /// Subtitle of the profile backup row in the settings hub
  ///
  /// In en, this message translates to:
  /// **'Settings, lists and statistics for another device'**
  String get profileBackupSummary;

  /// Title of the screen that saves the profile file
  ///
  /// In en, this message translates to:
  /// **'Export profile'**
  String get profileExportTitle;

  /// Explains what the exported profile carries and that music files stay out
  ///
  /// In en, this message translates to:
  /// **'Save a file with your settings, lists, saved lyrics and listening history. Your music files are not included: the new device scans its own folders.'**
  String get profileExportBody;

  /// Section title of the export screen that lists the categories in the file
  ///
  /// In en, this message translates to:
  /// **'What the file includes'**
  String get profileExportIncludesTitle;

  /// Profile category with the visual and behavioural preferences
  ///
  /// In en, this message translates to:
  /// **'Settings and appearance'**
  String get profileSettingsSection;

  /// Details of the settings category of a profile
  ///
  /// In en, this message translates to:
  /// **'Accent color, icon pack, app icon, language, audio, playback and Discover.'**
  String get profileSettingsHint;

  /// Profile category with custom playlists and favorite tracks
  ///
  /// In en, this message translates to:
  /// **'Lists and favorites'**
  String get profileListsSection;

  /// Details of the lists category of a profile
  ///
  /// In en, this message translates to:
  /// **'Your playlists and favorite tracks. The new device looks each song up in its own library.'**
  String get profileListsHint;

  /// Profile category with the play history
  ///
  /// In en, this message translates to:
  /// **'Listening statistics'**
  String get profileStatisticsSection;

  /// Details of the statistics category of a profile
  ///
  /// In en, this message translates to:
  /// **'Play history, so the most played, the activity chart and the streak carry over.'**
  String get profileStatisticsHint;

  /// Profile category with the lyrics Alloy saved
  ///
  /// In en, this message translates to:
  /// **'Saved lyrics'**
  String get profileLyricsSection;

  /// Details of the saved lyrics category of a profile
  ///
  /// In en, this message translates to:
  /// **'The lyrics Alloy saved from tags or online, with their translations. They make the file bigger.'**
  String get profileLyricsHint;

  /// Profile category with the folders the device scan skips
  ///
  /// In en, this message translates to:
  /// **'Excluded folders'**
  String get profileExcludedFoldersSection;

  /// Details of the excluded folders category of a profile
  ///
  /// In en, this message translates to:
  /// **'The folders the device scan skips.'**
  String get profileExcludedFoldersHint;

  /// Button that exports and saves the profile file
  ///
  /// In en, this message translates to:
  /// **'Save profile file'**
  String get profileExportAction;

  /// Button state while the profile file is written
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get profileExportSaving;

  /// Confirmation after the profile file was written
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String profileExportedTo(String path);

  /// Error shown when the profile file cannot be written
  ///
  /// In en, this message translates to:
  /// **'Could not save the profile file'**
  String get profileExportFailed;

  /// Privacy note under the export action
  ///
  /// In en, this message translates to:
  /// **'The file is readable text: anyone with it can see your lists and settings. Keep it somewhere safe.'**
  String get profileExportNote;

  /// Section title of the export screen that leads to the import flow
  ///
  /// In en, this message translates to:
  /// **'Moving to another phone?'**
  String get profileImportSection;

  /// Subtitle of the row that opens the import screen
  ///
  /// In en, this message translates to:
  /// **'Use a profile file saved on another device'**
  String get profileImportSummary;

  /// Title of the screen that reads a profile file
  ///
  /// In en, this message translates to:
  /// **'Import profile'**
  String get profileImportTitle;

  /// Explains the import flow and that the listener chooses the categories
  ///
  /// In en, this message translates to:
  /// **'Choose the file you exported on the other device. You decide what to bring over before anything changes.'**
  String get profileImportBody;

  /// Button that opens the file picker for a profile
  ///
  /// In en, this message translates to:
  /// **'Choose profile file'**
  String get profileImportChoose;

  /// Button state while the profile file is decoded
  ///
  /// In en, this message translates to:
  /// **'Reading…'**
  String get profileImportReading;

  /// Hint under the import button about the file type
  ///
  /// In en, this message translates to:
  /// **'Only .json files exported by Alloy'**
  String get profileImportFileHint;

  /// Error shown when the picked file is not a profile
  ///
  /// In en, this message translates to:
  /// **'That file is not a valid Alloy profile'**
  String get profileImportInvalid;

  /// Error shown when the profile file format is newer than this build
  ///
  /// In en, this message translates to:
  /// **'This profile was created by a newer version of Alloy'**
  String get profileImportNewer;

  /// Title of the dialog with the import categories
  ///
  /// In en, this message translates to:
  /// **'What do you want to import?'**
  String get profileImportDialogTitle;

  /// Explains that unmarked categories are left untouched
  ///
  /// In en, this message translates to:
  /// **'Only the marked categories change on this device. Everything else keeps its current value.'**
  String get profileImportDialogBody;

  /// Import category for the visual and behavioural preferences
  ///
  /// In en, this message translates to:
  /// **'Settings and appearance'**
  String get profileImportSettings;

  /// Details of the settings import category
  ///
  /// In en, this message translates to:
  /// **'Accent, icons, language, audio and playback.'**
  String get profileImportSettingsHint;

  /// Import category for custom playlists and favorite tracks
  ///
  /// In en, this message translates to:
  /// **'Lists and favorites'**
  String get profileImportLists;

  /// Details of the lists import category
  ///
  /// In en, this message translates to:
  /// **'Playlists and favorite tracks found in this library.'**
  String get profileImportListsHint;

  /// Import category for the folders the device scan skips
  ///
  /// In en, this message translates to:
  /// **'Excluded folders'**
  String get profileImportExcludedFolders;

  /// Details of the excluded folders import category
  ///
  /// In en, this message translates to:
  /// **'Replaces the folders this device skips when scanning.'**
  String get profileImportExcludedFoldersHint;

  /// Import category for the play history
  ///
  /// In en, this message translates to:
  /// **'Listening statistics'**
  String get profileImportStatistics;

  /// Details of the statistics import category
  ///
  /// In en, this message translates to:
  /// **'Adds the imported plays to the history; existing plays are kept.'**
  String get profileImportStatisticsHint;

  /// Import category for the lyrics Alloy saved
  ///
  /// In en, this message translates to:
  /// **'Saved lyrics'**
  String get profileImportLyrics;

  /// Details of the saved lyrics import category
  ///
  /// In en, this message translates to:
  /// **'Restores the saved lyrics and translations found in this library.'**
  String get profileImportLyricsHint;

  /// Button that applies the marked import categories
  ///
  /// In en, this message translates to:
  /// **'Import selected'**
  String get profileImportAction;

  /// Hint shown when every import category is unchecked
  ///
  /// In en, this message translates to:
  /// **'Select at least one category'**
  String get profileImportNothingSelected;

  /// Error shown when applying the profile fails
  ///
  /// In en, this message translates to:
  /// **'Could not import the profile'**
  String get profileImportFailed;

  /// Title of the report shown after importing a profile
  ///
  /// In en, this message translates to:
  /// **'Profile imported'**
  String get profileImportReportTitle;

  /// Lists carried over by the import report
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No lists} =1{1 list} other{{count} lists}}'**
  String profileImportReportLists(int count);

  /// Tracks carried over by the import report
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tracks} =1{1 track} other{{count} tracks}}'**
  String profileImportReportTracks(int count);

  /// Favorites carried over by the import report
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No favorites} =1{1 favorite} other{{count} favorites}}'**
  String profileImportReportFavorites(int count);

  /// Plays carried over by the import report
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No plays} =1{1 play} other{{count} plays}}'**
  String profileImportReportPlays(int count);

  /// Tracks whose saved lyrics were carried over by the import report
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song with lyrics} other{{count} songs with lyrics}}'**
  String profileImportReportLyrics(int count);

  /// Cached lyrics translations carried over by the import report
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 translation} other{{count} translations}}'**
  String profileImportReportTranslations(int count);

  /// Tracks of the profile that do not exist on this device
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 track was not found in this library} other{{count} tracks were not found in this library}}'**
  String profileImportReportMissing(int count);

  /// Import report shown when no category matched the local data
  ///
  /// In en, this message translates to:
  /// **'There was nothing to import into this device'**
  String get profileImportReportNothing;

  /// Settings row and screen that offer in-app updates
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updatesTitle;

  /// Subtitle of the updates settings row
  ///
  /// In en, this message translates to:
  /// **'Check for a new release'**
  String get updatesSummary;

  /// Switch that enables the daily background update check
  ///
  /// In en, this message translates to:
  /// **'Notify me about new versions'**
  String get updatesNotificationsTitle;

  /// Subtitle of the background update notifications switch
  ///
  /// In en, this message translates to:
  /// **'Checks once a day and posts a notification when a release is available.'**
  String get updatesNotificationsSummary;

  /// Toast shown when the notification permission is denied
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Turn them on in the system settings to get update alerts.'**
  String get updatesNotificationsDenied;

  /// Title of the update notification
  ///
  /// In en, this message translates to:
  /// **'New Alloy version available'**
  String get updatesNotificationTitle;

  /// Body of the update notification
  ///
  /// In en, this message translates to:
  /// **'Version {version} is ready to install.'**
  String updatesNotificationBody(String version);

  /// Description of the notification channel in the Android settings
  ///
  /// In en, this message translates to:
  /// **'One alert a day when a new version is published.'**
  String get updatesNotificationChannelDescription;

  /// Button that reads the release manifest
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updatesCheck;

  /// Progress label while the release manifest loads
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get updatesChecking;

  /// Result of a check with nothing newer
  ///
  /// In en, this message translates to:
  /// **'You are on the latest version'**
  String get updatesUpToDate;

  /// New release found
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updatesAvailable(String version);

  /// Version of the running build
  ///
  /// In en, this message translates to:
  /// **'Installed version: {version}'**
  String updatesInstalled(String version);

  /// Heading above the release notes
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updatesNotes;

  /// Postpones a release without installing it
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updatesLater;

  /// Starts the download and install of a release
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updatesUpdate;

  /// Progress label while the APK downloads
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get updatesDownloading;

  /// APK verified and waiting for the system installer
  ///
  /// In en, this message translates to:
  /// **'The download finished. Install it now.'**
  String get updatesReady;

  /// Opens the system installer for the downloaded APK
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get updatesInstall;

  /// Title of the install permission prompt
  ///
  /// In en, this message translates to:
  /// **'Allow installs from Alloy'**
  String get updatesPermissionTitle;

  /// Explains the install unknown apps permission
  ///
  /// In en, this message translates to:
  /// **'Android needs your permission to install apps from Alloy. Open the settings and turn on installs for this app.'**
  String get updatesPermissionBody;

  /// Opens the system screen that grants installs
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get updatesOpenSettings;

  /// System installer launch in progress
  ///
  /// In en, this message translates to:
  /// **'Opening the installer…'**
  String get updatesInstalling;

  /// Generic update failure; details go to the log
  ///
  /// In en, this message translates to:
  /// **'The update failed. Try again.'**
  String get updatesFailed;

  /// Label of the lossless downloader destination and screen title
  ///
  /// In en, this message translates to:
  /// **'Fetch'**
  String get downloaderTitle;

  /// Intro text of the lossless downloader screen
  ///
  /// In en, this message translates to:
  /// **'Search a song or album and download it with its tags, cover and synced lyrics.'**
  String get downloaderIntro;

  /// Hint of the downloader search field
  ///
  /// In en, this message translates to:
  /// **'Song or album'**
  String get downloaderSearchHint;

  /// Failure message when the catalog search fails
  ///
  /// In en, this message translates to:
  /// **'The catalog could not be searched.'**
  String get downloaderSearchFailed;

  /// Empty state when the catalog search returns nothing
  ///
  /// In en, this message translates to:
  /// **'No matches found'**
  String get downloaderNoResults;

  /// Section title for album matches in the downloader
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get downloaderAlbumsSection;

  /// Section title for track matches in the downloader
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get downloaderTracksSection;

  /// Tooltip of the action that downloads one track
  ///
  /// In en, this message translates to:
  /// **'Download track'**
  String get downloaderDownloadTrack;

  /// Action that downloads every track of an album
  ///
  /// In en, this message translates to:
  /// **'Download album'**
  String get downloaderDownloadAlbum;

  /// Title of the sheet that lists the download queue
  ///
  /// In en, this message translates to:
  /// **'Download queue'**
  String get downloaderQueueTitle;

  /// Label of a download waiting for its turn in the queue
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get downloaderQueueQueued;

  /// Label of a download the listener cancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get downloaderQueueCancelled;

  /// Empty state of the download queue sheet
  ///
  /// In en, this message translates to:
  /// **'Nothing is queued'**
  String get downloaderQueueEmpty;

  /// Summary bar while the queue downloads a track
  ///
  /// In en, this message translates to:
  /// **'Downloading {current} of {total}'**
  String downloaderQueueSummaryActive(int current, int total);

  /// Failure count appended to the download queue summary
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 failed} other{{count} failed}}'**
  String downloaderQueueFailedCount(int count);

  /// Summary of an album download result
  ///
  /// In en, this message translates to:
  /// **'{success} of {total} downloaded'**
  String downloaderBatchResult(int success, int total);

  /// Toast shown when the file was saved
  ///
  /// In en, this message translates to:
  /// **'Download complete'**
  String get downloaderSuccess;

  /// Toast shown when the download failed
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloaderFailed;

  /// Toast and title shown when the download was cancelled
  ///
  /// In en, this message translates to:
  /// **'Download cancelled'**
  String get downloaderCancelled;

  /// Shows where the saved file landed
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String downloaderSavedTo(String path);

  /// Shows the size of the saved file
  ///
  /// In en, this message translates to:
  /// **'Size: {size}'**
  String downloaderFileSize(String size);

  /// Progress line while the audio downloads
  ///
  /// In en, this message translates to:
  /// **'Downloading {received} of {total}'**
  String downloaderProgress(String received, String total);

  /// Warning when the cover was skipped
  ///
  /// In en, this message translates to:
  /// **'The cover could not be downloaded; the file has no cover.'**
  String get downloaderWarningCover;

  /// Warning when the lyrics were skipped
  ///
  /// In en, this message translates to:
  /// **'The lyrics were empty or not valid LRC; they were not embedded.'**
  String get downloaderWarningLyrics;

  /// Warning when the metadata write failed
  ///
  /// In en, this message translates to:
  /// **'The file was saved, but its tags could not be written.'**
  String get downloaderWarningMetadata;

  /// Failure message for a network error
  ///
  /// In en, this message translates to:
  /// **'The audio could not be downloaded.'**
  String get downloaderErrorNetwork;

  /// Failure message when the download is not playable audio
  ///
  /// In en, this message translates to:
  /// **'The server did not return a valid audio file.'**
  String get downloaderErrorNotAudio;

  /// Failure message for a file system error
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved.'**
  String get downloaderErrorFileSystem;

  /// Failure message for an invalid input
  ///
  /// In en, this message translates to:
  /// **'The track has no valid audio URL.'**
  String get downloaderErrorInvalidInput;

  /// Failure message when the listener cancelled the download
  ///
  /// In en, this message translates to:
  /// **'The download was cancelled.'**
  String get downloaderErrorCancelled;

  /// Failure message for an unknown error
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get downloaderErrorUnknown;

  /// Toast shown when a file opened from another app cannot be played
  ///
  /// In en, this message translates to:
  /// **'Could not open this audio file'**
  String get openAudioFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
