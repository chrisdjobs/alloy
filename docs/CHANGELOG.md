# Changelog

All notable changes to Alloy are documented here. The Flutter app version lives
in [`app/pubspec.yaml`](../app/pubspec.yaml); the future web app will read this
file.

## Unreleased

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
