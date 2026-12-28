# Changelog

All notable changes to Alloy are documented here. The Flutter app version lives
in [`app/pubspec.yaml`](../app/pubspec.yaml); the future web app will read this
file.

## 0.9.0 - 2026-12-28

- The now-playing overflow menu now offers Details for the track being played,
  showing its file, format, size, length and play count.
- Android now lists Alloy in the system "Open with" chooser for audio files.
  The opened file plays right away and replaces the current queue; a file that
  is already in the library plays as its stored track, and any other file stays
  out of the library and the statistics, with favorite, add to playlist, edit,
  pin and hide actions hidden for it.
- Albums are now grouped by album title and album artist (falling back to the
  track artist when the album has no album artist), so soundtracks and
  compilations whose tracks credit different artists show as one album instead
  of one card per artist.

## 0.8.0 - 2026-12-27

- Fetch downloads now run from a visible queue: a summary row under the search
  field opens a download queue sheet with live progress and status per track
  (queued, downloading, succeeded, failed or cancelled). Failed or cancelled
  tracks can be retried, several at once, and queued or downloading items can
  be cancelled; download buttons stay usable while the queue runs so more
  tracks and albums can be added. The queue lives for the session, and a
  single toast reports the outcome when it becomes idle.

## 0.7.1 - 2026-12-26

- Album downloads in Fetch now save every track inside an `Artist - Album`
  folder (`Unknown Artist` when the album has no artist) in the downloads
  folder, while single tracks stay directly in `Alloy`.
- Fetch downloads can now be saved where you choose: Settings > Music and
  storage gains a Download folder row (web build only) that changes the folder
  the files go into. A chosen folder gets an `Alloy` subfolder, and on Android
  10+ the folder is picked with the system folder picker so folders on an SD
  card work without storage permissions. The Fetch screen also gains a
  three-dot menu with a Download folder shortcut to that setting.
- Failed tracks in the Fetch result card now have a Retry button that
  downloads only that track and replaces its result without clearing the rest
  of the batch.
- Online lyrics fetched from LRCLIB now stay saved across library rescans and
  show up right away in the lyrics view and Home lyric statistics.

## 0.7.0 - 2026-12-25

- Library options sheets now cover every section of the design: Albums
  switch between Circles, Rounded and List views with 2, 3 or 4 columns;
  Artists switch between Grid, Circles and List cards, and gain Group by
  (song or album artist), Hide `<unknown>` and Split collaborations. Every
  sheet shares Tabs to show, hide and reorder the tab bar (one tab always
  stays visible) and Tab size (large, medium, small); all choices are saved
  in settings and travel in profile backups. Track rows without an artist
  credit now show `<unknown>`.
- Each Library tab (Tracks, Playlists, Artists, Albums) now has its own header
  options icon and sheet with its own sort order, saved in settings and
  profile backups. Tracks adds year newest/oldest and most played (ten orders)
  and keeps the Show duration switch; playlists sort by name or recently
  added, artists by name, most tracks, most albums or plays, and albums by
  title, year, date added, artist, tracks or plays.
- Fetch download failures now show only the short reason in the result card;
  the technical error output is written to the log instead of filling the
  screen. Result covers show a small spinner while they download, so a real
  cover is never mistaken for a missing one.
- Fetch now also searches YouTube Music and downloads its tracks as their
  native M4A stream with yt-dlp: on Android with a bundled Python runtime and
  self-updating yt-dlp, on Linux with the system `yt-dlp` binary; cover, tags
  and synced lyrics are embedded and nothing is transcoded.
- Fetch now prefers native 320 kbps MP3 over lossless and never offers MP3
  files below 320 kbps; nothing is transcoded, so catalogs that only have
  lower-bitrate MP3 are skipped.
- Fetch searches Jamendo, the Free Music Archive, Audius and Musopen
  alongside Internet Archive, merges the results and keeps the best format
  for the same title and artist. Jamendo needs a free `JAMENDO_CLIENT_ID`
  (see `.env.example`); the other catalogs need no key.
- Internet Archive items without real artwork no longer show its waveform
  thumbnail as the cover: they keep the placeholder cover instead.
- The Cover color accent option is now labelled Album cover color (Color de la
  portada in Spanish) and explains in plain words what it does: it takes the
  main color of the playing track's cover, and since the whole app repaints
  when the song changes, animations may run slower.
- The lyrics view brings back the three-dot menu at the top right of the
  now-playing header: it opens the lyrics options (search synced lyrics by
  default and translate lyrics automatically).
- New installs default the accent color to the app icon colors instead of the
  playing track's cover color; existing settings are kept.
- Cover-derived accents are stronger and more saturated: a dark purple cover
  now paints the seek bar and play button vivid violet instead of pale
  lavender (cached artwork colors are re-extracted once).
- The text sent with a shared card or copied from the share screen now carries
  only the track credit (`Song – Artist • Album`, album only when present);
  lyrics never leave the card.
- Fixed the lyrics card of the shared MP4 running out of sync with its audio
  on MP3 tracks: the audio segment is cut frame by frame at the selected time
  (skipping ID3 tags and VBR metadata) instead of by byte proportion, which
  counted cover-art tags as audio. Decoded formats are sliced by sample time
  for the same reason.

## 0.6.2 - 2026-12-22

- Fixed sharing a card getting stuck on "Preparing…" on Android: the video
  encoder now converts frames and drains the codecs on a worker thread instead
  of blocking the main thread until Android showed its not-responding dialog.
- Sharing now includes audio from every local format, not only MP3: FLAC, OGG,
  OPUS and M4A tracks are decoded and re-encoded to AAC (M4A). Tapping Share
  or Save before the screen finishes loading no longer drops the audio or
  leaves the button stuck, and the "no audio" hint no longer claims a local
  file is missing when the track cannot provide an audio segment.
- Settings is now grouped into three sections — Preferences (appearance,
  language, audio), Library and data (music and storage, profile backup) and
  App (updates, privacy, about) — instead of one flat list.
- New installs default the active tab pill, accent source and Home glow to the
  playing track's cover color; existing settings are kept.
- General appearance now shows a hint when the accent source is Cover color:
  the theme follows the playing track's cover and the app repaints when the
  song changes.

## 0.6.1 - 2026-12-21

- The web build's Downloads tab is now Fetch (Traer in Spanish) and searches
  instead of asking for a URL: type a song or album, pick a track or open an
  album to download it (or the whole album). Matches come from Internet
  Archive's audio items, with the iTunes Search API resolving bare track names
  to their album. FLAC is preferred but M4A, OGG, OPUS and MP3 are accepted
  too, and every result and album row shows the format and file size. Every
  file gets its title, artist, album, album artist, genre, year and track
  numbers, the cover and synced LRCLIB lyrics when available. Album downloads
  show per-track progress, can be cancelled, and finish with a summary of
  successes and failures. Finished files are published into the public
  `Downloads/Alloy` folder (the same place shared videos land) instead of
  app-specific storage. The store build still hides the tab.

## 0.6.0 - 2026-12-21

- Fixed Alloy closing right after pressing play on Android 11 and older: the
  playback notification asked the system for a compact button past the end of
  its actions, so the system rejected the notification and killed the app.
- New Downloads tab in the web flavor build: a lossless FLAC downloader that
  takes a resolved audio URL, a cover URL, synced LRC lyrics and the usual tags,
  retries network timeouts, rejects non-FLAC responses, embeds the cover,
  lyrics and tags, and saves the finished `.flac` in `Downloads/Alloy` with
  progress and warnings. The store build does not show it.

## 0.5.0 - 2026-12-21

- Appearance → General now picks one accent source at a time: a fixed swatch,
  the app icon's colors, the system colors or the playing track's cover color
  (falling back to the icon preset while nothing has a cover). Onboarding
  offers the same choices.
- The active tab pill and the Home header glow can follow the playing track's
  cover color, in addition to the app icon colors and the accent.
- The home-screen widget's title now scrolls sideways in a seamless loop when
  it does not fit and a track is playing, matching the app's marquee with a
  two-second hold between passes. It stays still when paused or when the title
  fits. Tapping the widget body opens the app again instead of an error page.

## 0.4.0 - 2026-12-21

- The playback notification now stays in the shade while paused, and swiping
  it away pauses playback instead of leaving music playing with no controls.
- Widget and notification play/pause and skip buttons work after Android
  closes Alloy in the background: the widget falls back to a media-button
  broadcast when no playback engine is cached, and widget appearance changes
  redraw it reliably.
- Settings → Appearance → Widget now opens with a live preview of the widget
  (a wide bar and a square, with the current track or a sample track and demo
  cover while nothing plays), and the Home row comes before Widget.
- The home-screen widget's shape decides where the cover goes: Bar paints it
  across the whole widget, Square shows it as a rounded square on the left
  of the track text, and Cover at the edge keeps it flush against the edge.
  It adapts to its size on Android 12+: a one-row widget keeps the controls
  in a row so elapsed and total time fit without crowding, a taller square
  stacks them, and a narrow widget hides previous and next. The live preview
  in Settings mirrors the cover placement and both layouts.

## 0.3.5 - 2026-12-19

- Android's media controls now work after Android closes Alloy in the
  background. Play from the notification or a media button restores the saved
  queue, track and position before resuming, and next/previous restore the
  queue before skipping instead of acting on an empty player. The startup scan
  also no longer fails with a permission error when the app wakes from a media
  button without an open screen.
- The Android home-screen widget is here: it shows the current track's cover,
  title and artist with previous, play/pause and next buttons (plus elapsed
  and total time when its switch is on). Its shape (bar, square or cover at
  the edge), background (cover color, blurred cover, dark or translucent),
  play button color (white or accent) and the cover, previous/next and time
  switches all apply live. The widget follows playback and the current cover
  while Alloy's playback engine is running, and appearance changes reach it
  right away.
- Settings → Appearance → Widget is now wired: its shape (bar, square, cover at
  the edge), background (cover color, blurred cover, dark, translucent), play
  button color (white, accent) and the cover, previous/next and time switches
  drive the Android home-screen widget. The pending hint is gone.
- Settings → Appearance → Home is now wired: the Home sections (quick access,
  mixes, recently played, most played, activity and statistics) can be switched
  off and dragged into the order Home follows. The header options placeholder
  is gone.
- The queue sheet now opens instantly at the playing track even when it sits
  near the end of a long queue. A fixed row height lets the list jump straight
  to that row without first building and loading the covers of every row above
  it.
- A fatal widget error now shows a calm, dark screen in Alloy's style with a
  Restart button (plus collapsible technical details in debug builds) instead
  of Flutter's red error screen.
- Appearance now opens a hub with three sections: General, Widget and Home.
  General carries the wired app icon, accent color, icon pack, bottom bar tab
  order, search button in the bar, startup destination and active tab pill
  colors; when Library is the start tab, the section it opens on is picked
  right there. The system colors switch is stored for a later Material You
  integration. Widget and Home open pages designed after the references, with
  their controls marked coming soon.
- The now-playing header no longer shows its output button or its menu while
  the lyrics are open, so the lyrics fill the screen.
- The audio output can now be chosen from the now-playing header and from
  Settings → Audio. On Linux the dialog lists the outputs mpv knows about and
  moves the sound to the one tapped. On Android the list is read-only, because
  the system keeps the media route: it shows the connected outputs, marks the
  one media is expected to use and offers a shortcut to the system sound
  settings. Elsewhere the row and the button stay hidden.
- The device scan now runs on its own. On a first launch the onboarding scans
  the whole device instead of asking for a folder (desktop keeps the folder
  picker), and every later start rescans it from Home, with the progress shown
  under the header, so new files appear without a manual scan. Folders that are
  not music (WhatsApp, notifications, alarms, ringtones, podcasts, audiobooks,
  downloads and voice recordings) are skipped by default.

## 0.3.4 - 2026-12-13

- The waveform of a track now appears right away on device. The platform
  decoder reads one compressed frame at a time with a round trip to the codec
  process per frame, so a whole track went through that trip a few thousand
  times and took far longer than the audio itself. The track is now cut into
  ranges that decode at the same time, each with its own extractor and decoder,
  and their energy windows are merged by presentation time. On a mid-range
  phone a five minute track went from about 17 seconds to about 5, and a four
  minute one to under 4 seconds; a cached waveform still appears instantly.
  Playback does not stutter while a waveform decodes.

## 0.3.3 - 2026-12-12

- The waveform of a track now appears much faster on device. The seek bar used
  to convert the whole track into a temporary WAV and reduce that file to
  peaks; the platform decoder now streams the audio and measures the energy
  of short windows on the way, so a full track costs one decode with no
  temporary file and no second pass. Skipping tracks also stops the running
  decode instead of letting it finish. The `audio_decoder` package is gone:
  Android uses its own `MediaCodec` path for the waveform and for the share
  video's audio, and Linux uses the system `ffmpeg` when it is installed
  (without it the seek bar keeps its plain progress line).

## 0.3.2 - 2026-12-12

- The player cover no longer blinks when the track changes: the next cover is
  prepared in the background, so title and artwork swap on the same frame, and
  when a skip lands before it is ready the previous cover stays on screen
  instead of flashing the placeholder. Playback also no longer waits for the
  current track's artwork extraction. The system notification may show without
  artwork for a moment on the first load of a queue.
- Cover-derived accents are now stronger and truer to the artwork: reds and
  pinks stay strong instead of turning pale, vivid colors keep their
  saturation, and covers without a hue (black and white art) get a crisp
  near-white accent instead of a washed-out grey. The darkened backdrop
  gradient is unchanged.
- Share cards now travel as a video on Android. The card and the audio segment
  are muxed into one MP4 with the platform encoder (no FFmpeg binary), so
  WhatsApp, Instagram and the like open it as a story or a status instead of
  receiving a loose image and an MP3. The lyrics card moves its active line
  with the segment; a card shared with the audio switch off is a silent video.
  Saving writes the MP4 into `Downloads/Alloy`; Linux, which has no encoder
  yet, keeps saving the image and the audio segment.
- The release APKs build again: the bundled video encoder module now compiles
  against the same Android SDK as the app instead of API 33.

## 0.3.0 - 2026-12-11

- The now-playing seek bar now shows the real waveform of the track. The audio
  is decoded with the platform's own decoders (no FFmpeg) and its peaks are
  cached in the app's cache folder, so reopening a track does not decode it
  again. Skipping tracks cancels the pending decode of the previous one, so the
  seek bar only ever works on the track that is playing. The bars grow out of
  the progress line when the peaks arrive instead of snapping into place.
  Tracks that cannot be analysed, and the Discover preview, keep a plain
  progress line.

## 0.2.1 - 2026-12-10

- Profile backup now also carries the saved lyrics and their cached
  translations. The import dialog has its own category, and the report counts
  the songs with lyrics and the translations that the new library received.
  The audio files are still never included.

## 0.2.0 - 2026-12-10

- The `web` build can now update itself from GitHub releases: it checks for a
  new version on startup (at most every 6 hours), shows the release notes,
  downloads the APK, verifies its SHA-256 and opens the Android installer. A
  daily background check can post one notification per new version, with a
  switch in Settings → Updates; tapping the notification opens the update
  dialog. Store builds (F-Droid, Google Play) keep their own signing and are
  untouched.
- Settings now has Profile backup: export the settings, excluded folders,
  playlists, favorites and listening history to a JSON file, then import them
  on another device choosing the categories in a dialog. Tracks are matched in
  the new library by id, metadata fingerprint or title and artist, and the ones
  that are missing are reported instead of failing; audio files are never
  included.
- The Android playback notification now shows a favorite toggle instead of the
  stop button: the current track can be saved or removed from Favorites without
  opening the app. Linux media controls are unchanged.
- Discover's Save action now toggles the dealt track's favorite flag, with the
  heart filled and accented while it is a favorite; the list shows up in
  Playlists and Favorites.
- Every artist and album in the library now has its own options menu, mirroring
  the track menu: play, play next, queue, add to playlist, hide from library or
  statistics, pin on top, edit and delete (albums also open their artist).
  Deleting an artist or an album removes all of its files.
- New selection mode: long-press a track, artist or album (or use Select in its
  menu), mark more rows, Select all from the header and delete the marked
  tracks together. Each library section keeps its own selection while switching
  tabs.
- Pinned tracks stay on top of the tracks list and survive a rescan; artists and
  albums pin on top of their own sections for the session.
- New artist editor (name) and album editor (title, album artist, genre, year).
  Artists and albums are derived from tracks, so saving writes the values on
  every track of the group; the audio files and their tags are untouched.
- The queue can now be reordered while shuffle is on: dragging a row changes
  the playing order without reloading playback, and turning shuffle off still
  returns to the order the queue was built in.
- The now-playing screen now derives its accent color from the artwork, skipping
  black and lifting dark hues so the controls stay readable; tracks without a
  cover keep the theme accent.
- Share cards now save and share the image together with the audio segment.
  Saved files go to the public Downloads folder (`Downloads/Alloy`) on Android
  and Linux, so the gallery and other apps can reach them; sharing writes the
  files to a temporary folder the system can clean, and the receiving app gets
  real attachments instead of text only.
