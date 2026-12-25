import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Functional icons resolved for one icon pack.
///
/// Widgets read the active set through `context.icons` (see
/// `shared/design/visual_theme.dart`), so switching packs never touches them.
final class AppIconSet {
  /// Creates a set; every glyph the UI draws must be provided.
  const new({
    required this.library,
    required this.settings,
    required this.home,
    required this.discover,
    required this.downloader,
    required this.me,
    required this.play,
    required this.pause,
    required this.next,
    required this.previous,
    required this.folder,
    required this.track,
    required this.error,
    required this.shuffle,
    required this.refresh,
    required this.search,
    required this.collapse,
    required this.repeat,
    required this.repeatOne,
    required this.stop,
    required this.more,
    required this.close,
    required this.share,
    required this.save,
    required this.lyrics,
    required this.queue,
    required this.recent,
    required this.topPlayed,
    required this.mixes,
    required this.favorite,
    required this.favoriteFilled,
    required this.sort,
    required this.dragHandle,
    required this.calendar,
    required this.duration,
    required this.back,
    required this.forward,
    required this.check,
    required this.appearance,
    required this.widget,
    required this.language,
    required this.privacy,
    required this.audio,
    required this.speaker,
    required this.about,
    required this.licenses,
    required this.logs,
    required this.pass,
    required this.add,
    required this.edit,
    required this.delete,
    required this.playlistAdd,
    required this.equalizer,
    required this.duplicates,
    required this.notListened,
    required this.album,
    required this.artist,
    required this.playNext,
    required this.ringtone,
    required this.hide,
    required this.details,
    required this.sleepTimer,
    required this.speed,
    required this.pin,
    required this.select,
    required this.viewGrid,
    required this.viewCircles,
    required this.viewList,
    required this.columns,
    required this.sortAscending,
    required this.sortDescending,
    required this.sortYearNewest,
    required this.sortYearOldest,
    required this.sortRecentlyAdded,
    required this.sortOldestAdded,
    required this.mostPlayed,
    required this.songArtist,
    required this.albumArtist,
    required this.chevronUp,
    required this.chevronDown,
  });

  /// Library destination.
  final IconData library;

  /// Settings hub.
  final IconData settings;

  /// Home destination.
  final IconData home;

  /// Discover destination.
  final IconData discover;

  /// Lossless downloader destination.
  final IconData downloader;

  /// "Me" destination.
  final IconData me;

  /// Playback: play.
  final IconData play;

  /// Playback: pause.
  final IconData pause;

  /// Playback: next track.
  final IconData next;

  /// Playback: previous track.
  final IconData previous;

  /// Folder picker.
  final IconData folder;

  /// Generic track and the no-cover tile.
  final IconData track;

  /// Error state.
  final IconData error;

  /// Shuffle playback.
  final IconData shuffle;

  /// Rescan the library.
  final IconData refresh;

  /// Search the library.
  final IconData search;

  /// Collapse the now-playing screen.
  final IconData collapse;

  /// Repeat the queue.
  final IconData repeat;

  /// Repeat the current track.
  final IconData repeatOne;

  /// Stop playback.
  final IconData stop;

  /// Overflow menu.
  final IconData more;

  /// Clears or closes a temporary UI, such as the library search.
  final IconData close;

  /// Shares the current track.
  final IconData share;

  /// Saves a file to the device.
  final IconData save;

  /// Shows the lyrics of the current track.
  final IconData lyrics;

  /// Opens the playback queue.
  final IconData queue;

  /// Recently added shortcut.
  final IconData recent;

  /// Top played shortcut.
  final IconData topPlayed;

  /// Generated mixes shortcut.
  final IconData mixes;

  /// Favorites shortcut.
  final IconData favorite;

  /// Track flagged as favorite.
  final IconData favoriteFilled;

  /// Orders a list.
  final IconData sort;

  /// Reorders a list item by dragging it.
  final IconData dragHandle;

  /// A calendar day, used by the date filters.
  final IconData calendar;

  /// Track length.
  final IconData duration;

  /// Goes back to the previous screen.
  final IconData back;

  /// Opens the next screen of a row.
  final IconData forward;

  /// Marks the active option of a list.
  final IconData check;

  /// Appearance settings.
  final IconData appearance;

  /// Home-screen widget.
  final IconData widget;

  /// Language settings.
  final IconData language;

  /// Privacy settings.
  final IconData privacy;

  /// Audio settings.
  final IconData audio;

  /// Where the sound comes out.
  final IconData speaker;

  /// About the app.
  final IconData about;

  /// Open source licenses.
  final IconData licenses;

  /// Developer logs.
  final IconData logs;

  /// Passes the current discovery card.
  final IconData pass;

  /// Creates a playlist or adds a track to one.
  final IconData add;

  /// Renames a playlist.
  final IconData edit;

  /// Deletes a playlist.
  final IconData delete;

  /// Adds a track to a playlist.
  final IconData playlistAdd;

  /// Equalizer settings.
  final IconData equalizer;

  /// Tracks that look like the same song.
  final IconData duplicates;

  /// Tracks with no counted play.
  final IconData notListened;

  /// Opens the album of a track.
  final IconData album;

  /// Opens the artist of a track.
  final IconData artist;

  /// Inserts a track right after the current one.
  final IconData playNext;

  /// Sets a track as the phone ringtone.
  final IconData ringtone;

  /// Hides a track from a surface.
  final IconData hide;

  /// Technical details of a track.
  final IconData details;

  /// Sleep timer.
  final IconData sleepTimer;

  /// Playback speed.
  final IconData speed;

  /// Keeps an item on top of its section.
  final IconData pin;

  /// Marks an item in the selection mode.
  final IconData select;

  /// Grid view of the library sections.
  final IconData viewGrid;

  /// Circular cover view of the library sections.
  final IconData viewCircles;

  /// List view of the library sections.
  final IconData viewList;

  /// Covers per row of the albums grid.
  final IconData columns;

  /// Alphabetical ascending sort.
  final IconData sortAscending;

  /// Alphabetical descending sort.
  final IconData sortDescending;

  /// Sort by release year, newest first.
  final IconData sortYearNewest;

  /// Sort by release year, oldest first.
  final IconData sortYearOldest;

  /// Sort by the date added, newest first.
  final IconData sortRecentlyAdded;

  /// Sort by the date added, oldest first.
  final IconData sortOldestAdded;

  /// Sort by counted plays.
  final IconData mostPlayed;

  /// Group artists by the song artist tag.
  final IconData songArtist;

  /// Group artists by the album artist tag.
  final IconData albumArtist;

  /// Moves a library tab up.
  final IconData chevronUp;

  /// Moves a library tab down.
  final IconData chevronDown;
}

/// Single swap point for functional icons.
///
/// The static glyphs are the Lucide default, so existing call sites keep their
/// `const` widgets. Prefer `context.icons` in new code so the user's pack wins.
abstract final class AppIcons {
  /// Library destination (Lucide).
  static const IconData library = LucideIcons.library;

  /// Settings destination (Lucide).
  static const IconData settings = LucideIcons.settings;

  /// Home destination (Lucide).
  static const IconData home = LucideIcons.house;

  /// Discover destination (Lucide).
  static const IconData discover = LucideIcons.compass;

  /// Lossless downloader destination (Lucide).
  static const IconData downloader = LucideIcons.hardDriveDownload;

  /// "Me" destination (Lucide).
  static const IconData me = LucideIcons.user;

  /// Playback: play (Lucide).
  static const IconData play = LucideIcons.play;

  /// Playback: pause (Lucide).
  static const IconData pause = LucideIcons.pause;

  /// Playback: next track (Lucide).
  static const IconData next = LucideIcons.skipForward;

  /// Playback: previous track (Lucide).
  static const IconData previous = LucideIcons.skipBack;

  /// Folder picker (Lucide).
  static const IconData folder = LucideIcons.folder;

  /// Generic track (Lucide).
  static const IconData track = LucideIcons.music;

  /// Error state (Lucide).
  static const IconData error = LucideIcons.circleAlert;

  /// Shuffle playback (Lucide).
  static const IconData shuffle = LucideIcons.shuffle;

  /// Rescan the library (Lucide).
  static const IconData refresh = LucideIcons.refreshCw;

  /// Search the library (Lucide).
  static const IconData search = LucideIcons.search;

  /// Collapse the now-playing screen (Lucide).
  static const IconData collapse = LucideIcons.chevronDown;

  /// Repeat the queue (Lucide).
  static const IconData repeat = LucideIcons.repeat;

  /// Repeat the current track (Lucide).
  static const IconData repeatOne = LucideIcons.repeat1;

  /// Stop playback (Lucide).
  static const IconData stop = LucideIcons.square;

  /// Overflow menu (Lucide).
  static const IconData more = LucideIcons.ellipsisVertical;

  /// Clears or closes a temporary UI (Lucide).
  static const IconData close = LucideIcons.x;

  /// Shares the current track (Lucide).
  static const IconData share = LucideIcons.share2;

  /// Saves a file to the device (Lucide).
  static const IconData save = LucideIcons.download;

  /// Shows the lyrics of the current track (Lucide).
  static const IconData lyrics = LucideIcons.micVocal;

  /// Opens the playback queue (Lucide).
  static const IconData queue = LucideIcons.listMusic;

  /// Recently added shortcut (Lucide).
  static const IconData recent = LucideIcons.clock;

  /// Top played shortcut (Lucide).
  static const IconData topPlayed = LucideIcons.trendingUp;

  /// Generated mixes shortcut (Lucide).
  static const IconData mixes = LucideIcons.layers;

  /// Favorites shortcut (Lucide).
  static const IconData favorite = LucideIcons.heart;

  /// Track flagged as favorite; Lucide has no filled heart, so the Material
  /// glyph fills the state role in both packs.
  static const IconData favoriteFilled = Icons.favorite_rounded;

  /// Orders a list (Lucide).
  static const IconData sort = LucideIcons.arrowDownWideNarrow;

  /// Reorders a list item by dragging it (Lucide).
  static const IconData dragHandle = LucideIcons.gripHorizontal;

  /// A calendar day (Lucide).
  static const IconData calendar = LucideIcons.calendarDays;

  /// Track length (Lucide).
  static const IconData duration = LucideIcons.timer;

  /// Goes back (Lucide).
  static const IconData back = LucideIcons.arrowLeft;

  /// Opens the next screen of a row (Lucide).
  static const IconData forward = LucideIcons.chevronRight;

  /// Active option of a list (Lucide).
  static const IconData check = LucideIcons.check;

  /// Appearance settings (Lucide).
  static const IconData appearance = LucideIcons.palette;

  /// Home-screen widget (Lucide).
  static const IconData widget = LucideIcons.grid2X2;

  /// Language settings (Lucide).
  static const IconData language = LucideIcons.languages;

  /// Privacy settings (Lucide).
  static const IconData privacy = LucideIcons.shield;

  /// Audio settings (Lucide).
  static const IconData audio = LucideIcons.headphones;

  /// Audio output (Lucide).
  static const IconData speaker = LucideIcons.speaker;

  /// About the app (Lucide).
  static const IconData about = LucideIcons.info;

  /// Open source licenses (Lucide).
  static const IconData licenses = LucideIcons.scrollText;

  /// Developer logs (Lucide).
  static const IconData logs = LucideIcons.fileText;

  /// Passes the current discovery card (Lucide).
  static const IconData pass = LucideIcons.x;

  /// Creates a playlist or adds a track to one (Lucide).
  static const IconData add = LucideIcons.plus;

  /// Renames a playlist (Lucide).
  static const IconData edit = LucideIcons.pencil;

  /// Deletes a playlist (Lucide).
  static const IconData delete = LucideIcons.trash2;

  /// Adds a track to a playlist (Lucide).
  static const IconData playlistAdd = LucideIcons.listPlus;

  /// Equalizer settings (Lucide).
  static const IconData equalizer = LucideIcons.slidersHorizontal;

  /// Tracks that look like the same song (Lucide).
  static const IconData duplicates = LucideIcons.copy;

  /// Tracks with no counted play (Lucide).
  static const IconData notListened = LucideIcons.eyeOff;

  /// Opens the album of a track (Lucide).
  static const IconData album = LucideIcons.disc3;

  /// Opens the artist of a track (Lucide).
  static const IconData artist = LucideIcons.user;

  /// Inserts a track right after the current one (Lucide).
  static const IconData playNext = LucideIcons.listStart;

  /// Sets a track as the phone ringtone (Lucide).
  static const IconData ringtone = LucideIcons.bell;

  /// Hides a track from a surface (Lucide).
  static const IconData hide = LucideIcons.eyeOff;

  /// Technical details of a track (Lucide).
  static const IconData details = LucideIcons.info;

  /// Sleep timer (Lucide).
  static const IconData sleepTimer = LucideIcons.moon;

  /// Playback speed (Lucide).
  static const IconData speed = LucideIcons.gauge;

  /// Keeps an item on top of its section (Lucide).
  static const IconData pin = LucideIcons.pin;

  /// Marks an item in the selection mode (Lucide).
  static const IconData select = LucideIcons.squareCheck;

  /// Grid view of the library sections (Lucide).
  static const IconData viewGrid = LucideIcons.grid2X2;

  /// Circular cover view of the library sections (Lucide).
  static const IconData viewCircles = LucideIcons.circle;

  /// List view of the library sections (Lucide).
  static const IconData viewList = LucideIcons.list;

  /// Covers per row of the albums grid (Lucide).
  static const IconData columns = LucideIcons.columns3;

  /// Alphabetical ascending sort (Lucide).
  static const IconData sortAscending = LucideIcons.arrowDownAZ;

  /// Alphabetical descending sort (Lucide).
  static const IconData sortDescending = LucideIcons.arrowDownZA;

  /// Sort by release year, newest first (Lucide).
  static const IconData sortYearNewest = LucideIcons.arrowDown10;

  /// Sort by release year, oldest first (Lucide).
  static const IconData sortYearOldest = LucideIcons.arrowDown01;

  /// Sort by the date added, newest first (Lucide).
  static const IconData sortRecentlyAdded = LucideIcons.calendarArrowDown;

  /// Sort by the date added, oldest first (Lucide).
  static const IconData sortOldestAdded = LucideIcons.calendarArrowUp;

  /// Sort by counted plays (Lucide).
  static const IconData mostPlayed = LucideIcons.barChart3;

  /// Group artists by the song artist tag (Lucide).
  static const IconData songArtist = LucideIcons.fileMusic;

  /// Group artists by the album artist tag (Lucide).
  static const IconData albumArtist = LucideIcons.disc2;

  /// Moves a library tab up (Lucide).
  static const IconData chevronUp = LucideIcons.chevronUp;

  /// Moves a library tab down (Lucide).
  static const IconData chevronDown = LucideIcons.chevronDown;

  /// Lucide outline pack, the default.
  static const AppIconSet lucide = AppIconSet(
    library: AppIcons.library,
    settings: AppIcons.settings,
    home: AppIcons.home,
    discover: AppIcons.discover,
    downloader: AppIcons.downloader,
    me: AppIcons.me,
    play: AppIcons.play,
    pause: AppIcons.pause,
    next: AppIcons.next,
    previous: AppIcons.previous,
    folder: AppIcons.folder,
    track: AppIcons.track,
    error: AppIcons.error,
    shuffle: AppIcons.shuffle,
    refresh: AppIcons.refresh,
    search: AppIcons.search,
    collapse: AppIcons.collapse,
    repeat: AppIcons.repeat,
    repeatOne: AppIcons.repeatOne,
    stop: AppIcons.stop,
    more: AppIcons.more,
    close: AppIcons.close,
    share: AppIcons.share,
    save: AppIcons.save,
    lyrics: AppIcons.lyrics,
    queue: AppIcons.queue,
    recent: AppIcons.recent,
    topPlayed: AppIcons.topPlayed,
    mixes: AppIcons.mixes,
    favorite: AppIcons.favorite,
    favoriteFilled: AppIcons.favoriteFilled,
    sort: AppIcons.sort,
    dragHandle: AppIcons.dragHandle,
    calendar: AppIcons.calendar,
    duration: AppIcons.duration,
    back: AppIcons.back,
    forward: AppIcons.forward,
    check: AppIcons.check,
    appearance: AppIcons.appearance,
    widget: AppIcons.widget,
    language: AppIcons.language,
    privacy: AppIcons.privacy,
    audio: AppIcons.audio,
    speaker: AppIcons.speaker,
    about: AppIcons.about,
    licenses: AppIcons.licenses,
    logs: AppIcons.logs,
    pass: AppIcons.pass,
    add: AppIcons.add,
    edit: AppIcons.edit,
    delete: AppIcons.delete,
    playlistAdd: AppIcons.playlistAdd,
    equalizer: AppIcons.equalizer,
    duplicates: AppIcons.duplicates,
    notListened: AppIcons.notListened,
    album: AppIcons.album,
    artist: AppIcons.artist,
    playNext: AppIcons.playNext,
    ringtone: AppIcons.ringtone,
    hide: AppIcons.hide,
    details: AppIcons.details,
    sleepTimer: AppIcons.sleepTimer,
    speed: AppIcons.speed,
    pin: AppIcons.pin,
    select: AppIcons.select,
    viewGrid: AppIcons.viewGrid,
    viewCircles: AppIcons.viewCircles,
    viewList: AppIcons.viewList,
    columns: AppIcons.columns,
    sortAscending: AppIcons.sortAscending,
    sortDescending: AppIcons.sortDescending,
    sortYearNewest: AppIcons.sortYearNewest,
    sortYearOldest: AppIcons.sortYearOldest,
    sortRecentlyAdded: AppIcons.sortRecentlyAdded,
    sortOldestAdded: AppIcons.sortOldestAdded,
    mostPlayed: AppIcons.mostPlayed,
    songArtist: AppIcons.songArtist,
    albumArtist: AppIcons.albumArtist,
    chevronUp: AppIcons.chevronUp,
    chevronDown: AppIcons.chevronDown,
  );

  /// Material pack.
  static const AppIconSet material = AppIconSet(
    library: Icons.library_music_outlined,
    settings: Icons.settings_outlined,
    home: Icons.home_outlined,
    discover: Icons.explore_outlined,
    downloader: Icons.download_outlined,
    me: Icons.person_outline_rounded,
    play: Icons.play_arrow_rounded,
    pause: Icons.pause_rounded,
    next: Icons.skip_next_rounded,
    previous: Icons.skip_previous_rounded,
    folder: Icons.folder_open_rounded,
    track: Icons.music_note_rounded,
    error: Icons.error_outline_rounded,
    shuffle: Icons.shuffle_rounded,
    refresh: Icons.refresh_rounded,
    search: Icons.search_rounded,
    collapse: Icons.keyboard_arrow_down_rounded,
    repeat: Icons.repeat_rounded,
    repeatOne: Icons.repeat_one_rounded,
    stop: Icons.stop_rounded,
    more: Icons.more_vert_rounded,
    close: Icons.close_rounded,
    share: Icons.share_rounded,
    save: Icons.download_rounded,
    lyrics: Icons.mic_none_rounded,
    queue: Icons.queue_music_rounded,
    recent: Icons.schedule_rounded,
    topPlayed: Icons.trending_up_rounded,
    mixes: Icons.layers_outlined,
    favorite: Icons.favorite_border_rounded,
    favoriteFilled: Icons.favorite_rounded,
    sort: Icons.sort_rounded,
    dragHandle: Icons.drag_indicator_rounded,
    calendar: Icons.calendar_today_rounded,
    duration: Icons.timer_outlined,
    back: Icons.arrow_back_rounded,
    forward: Icons.chevron_right_rounded,
    check: Icons.check_rounded,
    appearance: Icons.palette_outlined,
    widget: Icons.widgets_outlined,
    language: Icons.translate_rounded,
    privacy: Icons.shield_outlined,
    audio: Icons.headset_rounded,
    speaker: Icons.speaker_rounded,
    about: Icons.info_outline_rounded,
    licenses: Icons.description_outlined,
    logs: Icons.article_outlined,
    pass: Icons.close_rounded,
    add: Icons.add_rounded,
    edit: Icons.edit_outlined,
    delete: Icons.delete_outline_rounded,
    playlistAdd: Icons.playlist_add_rounded,
    equalizer: Icons.equalizer_rounded,
    duplicates: Icons.copy_all_rounded,
    notListened: Icons.visibility_off_outlined,
    album: Icons.album_outlined,
    artist: Icons.person_outline_rounded,
    playNext: Icons.playlist_play_rounded,
    ringtone: Icons.notifications_none_rounded,
    hide: Icons.visibility_off_outlined,
    details: Icons.info_outline_rounded,
    sleepTimer: Icons.bedtime_outlined,
    speed: Icons.speed_rounded,
    pin: Icons.push_pin_outlined,
    select: Icons.check_box_outlined,
    viewGrid: Icons.grid_view_rounded,
    viewCircles: Icons.radio_button_unchecked_rounded,
    viewList: Icons.view_list_rounded,
    columns: Icons.view_column_rounded,
    sortAscending: Icons.sort_by_alpha_rounded,
    sortDescending: Icons.sort_by_alpha_rounded,
    sortYearNewest: Icons.arrow_downward_rounded,
    sortYearOldest: Icons.arrow_upward_rounded,
    sortRecentlyAdded: Icons.calendar_month_rounded,
    sortOldestAdded: Icons.calendar_month_rounded,
    mostPlayed: Icons.bar_chart_rounded,
    songArtist: Icons.audio_file_outlined,
    albumArtist: Icons.disc_full_rounded,
    chevronUp: Icons.keyboard_arrow_up_rounded,
    chevronDown: Icons.keyboard_arrow_down_rounded,
  );
}
