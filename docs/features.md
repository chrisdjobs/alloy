# Alloy — current features

Canonical list of what the Flutter app in `app/` does today. The future web app
is generated from this file; keep it current when a feature is added or
changed.

## Library

- Onboarding with folder selection, notification permission, accent color and
  usage tips.
- Local folder scanning on Android and Linux: reads tags, stores the catalog in
  Drift (SQLite), extracts embedded covers into a disk cache and reports scan
  progress.
- Android device scan with excluded folders.
- Tracks, albums and artists views; search across all three; seven track sort
  orders (title A/Z, newest/oldest, album, artist, duration).
- Track details and editor: metadata fields and a custom cover reference.
- Duplicate detection with copy deletion; playlists, favorites and play
  history move to the copy that is kept.
- "Not listened to" cleanup: passed and unfinished tracks, biggest first.
- Hide a track from the library and/or from statistics without deleting it.
- Set a track as the Android system ringtone (Android 10+).

## Playlists

- Favorites list plus custom playlists: create, rename, delete, add and remove
  tracks, collage covers.
- Playlists and favorites are stored locally alongside the library.

## Playback

- Queue with play, pause, seek, next and previous; shuffle; repeat off, all and
  one.
- Mini-player over the shell and a full now-playing screen with cover, seek bar,
  queue controls and track details.
- Playback speed and a sleep timer (end of track or custom time).
- Playback session restore on startup.
- Equalizer with presets and per-band control.
- Cover-derived gradient on the now-playing screen.
- OS media controls: Android notification/media session and Linux MPRIS/media
  keys.

## Lyrics

- Lyrics embedded in file tags, with timed and plain text display.
- LRCLIB as an optional online fallback when the listener allows online
  lyrics; hits are cached in the database.

## Home and Discover

- Home: recently added tracks and albums, generated mixes, real play
  statistics (most played, activity, streak) and a top-played screen.
- Discover: a card deck with new, forgotten and second-go filters, 30-second
  centered previews, save and dive-in actions.
- Discover options for previews on opening and returning to the previous queue
  on leaving.

## Share

- Share card editor with a track segment, synced lyrics selection, preview and
  image export/share.

## Personalization and settings

- Appearance: accent color (or derived from the app icon), icon pack and
  gradient presets.
- Language: English and Spanish.
- Music and storage: scan/rescan, device scan, excluded folders, duplicates and
  not-listened cleanup.
- Audio: equalizer.
- Privacy: no accounts, telemetry or tracking; the app works offline.
- About: version, licenses and project links.

## Platforms

- Android and Linux are first-class: both must build and run.
- iOS, macOS and Windows are not tested yet; they are kept buildable but do not
  block changes.

## Not built yet

- `web/` (this monorepo will add it later).
- Jellyfin or other remote sources, downloads, Android home-screen widget,
  animated/multi-color gradients, remote catalogs, profiles and gamification.
- Accounts, cloud sync and any kind of sync are out of scope.
