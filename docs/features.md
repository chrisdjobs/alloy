# Alloy — current features

Canonical list of what the Flutter app in `app/` does today. The web app is
generated from this file; keep it current when a feature is added or changed.

## Landing data

Machine-readable source for the Astro site in `web/` (`web/scripts/sync-features.mjs`).
One row per user-facing feature. The web renders only `released` rows; `featured`
rows appear in the landing card grid. Keep descriptions short, one line, no `|`
characters. Update this table whenever a feature is added or changed.

| id | name_es | name_en | desc_es | desc_en | status | featured |
| --- | --- | --- | --- | --- | --- | --- |
| search | Búsqueda | Search | Busca a la vez en pistas, álbumes y artistas. | Search tracks, albums and artists at once. | released | true |
| lyrics | Letras | Lyrics | Letras de los tags con tiempo o en texto plano, y LRCLIB cuando faltan. | Lyrics from tags, timed or plain, and LRCLIB when they are missing. | released | true |
| playlists | Listas y favoritos | Playlists and favorites | Crea listas, añade pistas y guarda favoritos, con carátulas de collage. | Create playlists, add tracks and save favorites, with collage covers. | released | true |
| share-card | Tarjetas para compartir | Share cards | Elige un fragmento y sus letras, y comparte o guarda la tarjeta como vídeo con el audio. | Pick a segment and its lyrics, then share or save the card as a video with the audio. | released | true |
| equalizer | Ecualizador | Equalizer | Presets y control por banda. | Presets and per-band control. | released | true |
| audio-output | Salida de audio | Audio output | Elige dónde suena la música: cambia de dispositivo en Linux y muestra la salida activa con acceso a los ajustes de sonido en Android. | Choose where music plays: switch the device on Linux and see the active output with a shortcut to the sound settings on Android. | released | false |
| media-controls | Controles del sistema | OS media controls | Notificación en Android con favorito que sigue respondiendo tras cerrar la app; MPRIS y teclas multimedia en Linux. | Android notification with a favorite toggle that keeps responding after the app closes; MPRIS and media keys on Linux. | released | true |
| cleanup-duplicates | Duplicados y limpieza | Duplicates and cleanup | Encuentra copias para borrar y pistas no escuchadas o a medias, de mayor a menor. | Finds copies to delete and unlistened or half-finished tracks, biggest first. | released | true |
| offline | Sin conexión | Offline first | Sin cuentas, sin anuncios ni tracking. Tu biblioteca se queda en tu dispositivo. | No accounts, no ads or tracking. Your library stays on your device. | released | true |
| theming | Personalización | Personalization | Color de acento y degradados que pueden salir del icono de la app o de la portada, pack de iconos y tema oscuro. | Accent color and gradients that can follow the app icon or the playing cover, icon pack and a dark theme. | released | true |
| local-library | Biblioteca local | Local library | Escanea el dispositivo (o tus carpetas en escritorio) y guarda el catálogo en SQLite, con carátulas y progreso en vivo. | Scans the device (or your folders on desktop) and stores the catalog in SQLite, with covers and live progress. | released | false |
| open-with | Abrir desde Archivos | Open from Files | Reproduce un audio elegido en el selector de Archivos de Android: reemplaza la cola al momento y, si no está en la biblioteca, no entra en ella ni en las estadísticas. | Plays an audio file picked in Android's Files chooser: replaces the queue right away and, when it is not in the library, never joins the library or the statistics. | released | false |
| playback | Reproducción | Playback | Cola con play, pausa, búsqueda, anterior y siguiente, aleatorio y tres modos de repetición. | Queue with play, pause, seek, previous and next, shuffle and three repeat modes. | released | false |
| now-playing | Pantalla de reproducción | Now playing | Carátula, forma de onda real del audio, letras, cola y degradado y color de acento que salen de la portada. | Cover, real audio waveform, lyrics, queue, and gradient and accent derived from the artwork. | released | false |
| mini-player | Mini-reproductor | Mini-player | Controla la música desde cualquier pantalla sin abrir el reproductor. | Control playback from any screen without opening the player. | released | false |
| lyrics-translation | Traducción de letras | Lyrics translation | Traducción opcional con Google Translate, guardada en la base de datos local. | Optional Google Translate translation, cached in the local database. | released | false |
| home | Inicio | Home | Recién añadido, mezclas generadas y estadísticas de escucha. | Recently added, generated mixes and listening statistics. | released | false |
| discover | Descubrir | Discover | Un mazo de cartas con previews de 30 segundos para redescubrir tu biblioteca y guardar favoritos. | A card deck with 30-second previews to rediscover your library and save favorites. | released | false |
| sort-orders | Diez órdenes | Ten sort orders | Ordena las pistas por título, fecha, álbum, artista, año, duración o reproducciones. | Sort tracks by title, date added, album, artist, year, duration or play count. | released | false |
| library-options | Opciones por pestaña | Per-tab options | Cada pestaña abre su hoja de opciones: vistas de álbumes y artistas, columnas, agrupación, órdenes, pestañas visibles y su tamaño, guardado en ajustes. | Each tab opens its options sheet: album and artist layouts, columns, grouping, sort orders, visible tabs and tab size, saved in settings. | released | false |
| device-scan | Escaneo automático | Automatic device scan | Escanea el dispositivo al abrir la app y salta carpetas que no son música, como WhatsApp o grabaciones de voz. | Scans the device when the app opens and skips non-music folders like WhatsApp or voice recordings. | released | false |
| sleep-timer | Temporizador | Sleep timer | Pausa al final de la pista o tras un tiempo que elijas. | Stops at the end of the track or after a time you choose. | released | false |
| track-editor | Editor de metadatos | Metadata editor | Edita una pista y su carátula, el nombre de un artista o los campos de un álbum. | Edits a track and its cover, an artist name or an album's fields. | released | false |
| library-menus | Menús de biblioteca | Library menus | Opciones por pista, artista y álbum: reproducir, encolar, ocultar, fijar, editar o borrar. | Per-track, artist and album options: play, queue, hide, pin, edit or delete. | released | false |
| multi-select | Selección múltiple | Multi-select | Mantén pulsado para marcar pistas, artistas o álbumes; selecciona todo y bórralos juntos. | Long-press to mark tracks, artists or albums; select all and delete them together. | released | false |
| hide-track | Ocultar pistas | Hide tracks | Oculta pistas, artistas o álbumes de la biblioteca o de las estadísticas sin borrarlos. | Hides tracks, artists or albums from the library or statistics without deleting them. | released | false |
| ringtone | Tono del sistema | System ringtone | Pon una pista como tono en Android 10 o superior. | Sets a track as the ringtone on Android 10+. | released | false |
| languages | Inglés y español | English and Spanish | Toda la interfaz en los dos idiomas. | The whole interface in both languages. | released | false |
| adaptive-shell | Diseño adaptativo | Adaptive layout | Navegación inferior en móvil y barra lateral en pantallas anchas. | Bottom navigation on phones and a sidebar on wide screens. | released | false |
| session-restore | Retomar la sesión | Session restore | Recuerda la cola y la pista al abrir la app y al despertarla desde la notificación. | Restores the queue and track when the app opens or wakes from the notification. | released | false |
| profile-backup | Copia del perfil | Profile backup | Lleva ajustes, listas, letras guardadas y estadísticas a otro dispositivo con un archivo JSON. | Moves settings, lists, saved lyrics and statistics to another device with a JSON file. | released | false |
| home-widget | Widget de inicio | Home-screen widget | Pista actual, portada y controles de reproducción en el inicio de Android, con forma, fondo y color configurables, tamaños adaptativos, título con desplazamiento y vista previa en vivo. | Current track, cover and playback controls on the Android home screen, with configurable shape, background and color, responsive sizes, a scrolling title and a live preview. | released | false |
| downloader | Traer | Fetch | Busca una canción o un álbum en varios catálogos, incluido YouTube Music, y descárgalo con etiquetas, carátula y letra sincronizada; cola de descargas con progreso y estado por pista, reintentar y cancelar, se puede seguir añadiendo mientras descarga, guarda cada álbum en su carpeta Artista - Álbum dentro de Descargas/Alloy o de la carpeta que elijas; solo en la versión web. | Search a song or album across several catalogs, including YouTube Music, and download it with tags, cover and synced lyrics; a download queue with per-track progress and status, retry and cancel, keeps accepting new downloads while it runs, and saves each album in an Artist - Album folder inside Downloads/Alloy or the folder you pick; web version only. | released | false |

## Library

- Onboarding with automatic device scan on Android (folder picker on
  desktop), notification permission, accent color and usage tips.
- Device scanning on Android at every app start and folder scanning on
  desktop: reads tags, stores the catalog in Drift (SQLite), extracts embedded
  covers into a disk cache and reports scan progress.
- Device scan exclusions: WhatsApp, notifications, alarms, ringtones, podcasts,
  audiobooks, downloads and voice recordings are skipped by default, and custom
  folders can be added.
- "Open with" on Android: Alloy appears in the system chooser for audio files.
  The chosen file replaces the current queue and plays immediately; a file
  outside the library stays out of the library and the statistics, and its
  menus hide favorite, add to playlist, edit, pin and hide actions.
- Albums are grouped by album title and album artist (falling back to the track
  artist when the album has no album artist), so soundtracks and compilations
  with different track artists stay one album.
- Tracks, playlists, albums and artists tabs; search across all three. Each
  tab opens its own options sheet from its header icon and remembers its
  options in settings and profile backups: Tracks sorts ten ways and shows or
  hides the duration; Playlists sorts by name or recently added; Artists
  switches between Grid, Circles and List, groups by song or album artist,
  hides `<unknown>`, splits collaborations and sorts five ways; Albums
  switches between Circles, Rounded and List, picks 2, 3 or 4 columns and
  sorts eight ways. Every sheet shares Tabs (show, hide and reorder the tab
  bar; one tab always stays visible) and Tab size (large, medium, small).
  Track rows without an artist credit show `<unknown>`.
- Options menu on every track, artist and album: play, play next, queue, add to
  playlist, hide, pin on top, edit and delete (album menus also open the
  artist). Deleting an artist or an album removes all of its files.
- Selection mode: long-press a row (or use Select in its menu), Select all from
  the header, then delete the marked tracks together; each section keeps its
  own selection while switching tabs.
- Pinned tracks stay on top of the tracks list across restarts; artists and
  albums pin on top of their own sections for the session.
- Track details and editor: metadata fields and a custom cover reference.
- Artist editor (name) and album editor (title, album artist, genre, year);
  saving writes the values on every track of the artist or album.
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

- Queue with play, pause, seek, next and previous; drag to reorder the rows,
  also while shuffled; shuffle; repeat off, all and one. The queue opens
  instantly at the playing track, however long the queue is.
- Mini-player over the shell and a full now-playing screen with cover, a seek
  bar drawn from the real audio waveform (a plain progress line while it loads
  or cannot be analysed; skipping tracks cancels the previous decode), queue
  controls and the track's technical details from the overflow menu.
- Playback speed and a sleep timer (end of track or custom time).
- Playback session restore on startup and when Android wakes the app from a
  media button after closing it in the background: the notification's play,
  next and previous controls restore the saved queue, track and position
  before acting.
- Equalizer with presets and per-band control.
- Audio output selector in the now-playing header and in Settings → Audio. On
  Linux it lists the outputs mpv knows about and moves the sound between them;
  on Android it shows the connected outputs, marks the one media is expected to
  use and opens the system sound settings, since the system keeps the route.
- Cover-derived gradient and accent on the now-playing screen.
- OS media controls: Android notification/media session and Linux MPRIS/media
  keys. The notification stays in the shade while paused, and dismissing it
  pauses playback instead of leaving music running without controls. Its
  favorite button saves or removes the current track without opening the app,
  and its play and skip buttons restore the saved queue when Android restarts
  the app from a media button.

## Lyrics

- Lyrics embedded in file tags, with timed and plain text display.
- A three-dot menu at the top right of the lyrics view opens the lyrics
  options: search synced lyrics by default and translate lyrics automatically.
- LRCLIB as an optional online fallback when the listener allows online
  lyrics; hits are cached in the database, survive library rescans of files
  without embedded lyrics and show up right away.
- Optional lyrics translation with Google Translate (off by default), cached
  in the database.

## Home and Discover

- Home: recently added tracks and albums, generated mixes, real play
  statistics (most played, activity, streak), a top-played screen and a header
  glow that can follow the app icon or the playing track's cover.
- Discover: a card deck with new, forgotten and second-go filters, 30-second
  centered previews, save to favorites and dive-in actions.
- Discover options for previews on opening and returning to the previous queue
  on leaving.

## Share

- Share card editor with a track segment, synced lyrics selection, preview and
  file export/share. The text sent with the files and copied from the screen
  is only the track credit (`Song – Artist • Album`), never the lyrics. On
  Android the export is one MP4 encoded on a worker thread, so the screen
  stays responsive: the lyrics card moves its active line with the segment,
  while the cover and details cards repeat a still frame, and the platform
  encoder muxes the audio in (silent when the audio switch is off). The audio
  segment comes from the track's local file: MP3 is cut on frame boundaries at
  the selected time without re-encoding (ID3 tags skipped, so lyrics and
  audio stay in sync), and every other local format (FLAC, OGG, OPUS, M4A) is
  decoded, sliced by sample time and re-encoded to AAC in M4A. Saving writes
  the video into the public Downloads folder (`Downloads/Alloy`), visible to
  the gallery and other apps, and sharing sends it from a temporary folder
  the system can clean. Linux has no video encoder yet, so saving there
  writes the image and the audio segment apart (MP3 cut, other formats as M4A
  when the host can convert them).

## Downloads

- Fetch tab (Traer in Spanish), only in the `web` flavor build (the store build
  hides the tab, its route, its settings entries and its start-tab chip):
  search a song or album and download individual tracks or a whole album.
  Search runs in parallel against Internet Archive, Jamendo, the Free Music
  Archive, Audius, Musopen and YouTube Music (Jamendo only when a free API key
  is configured at build time), and uses the iTunes Search API to resolve a
  bare track name to its album; results are grouped into albums and tracks per
  source and merged, keeping the best format for the same title and artist. An
  album opens a sheet with its track list, a download action per track and a
  download-all action; several of its tracks can be queued in a row without
  closing the sheet. Items without real artwork keep the placeholder cover
  instead of Internet Archive's waveform thumbnail, and a cover that is still
  downloading shows a small spinner. YouTube Music results are
  individual tracks offered as M4A with cover, artists, album and duration;
  they download the native AAC stream with yt-dlp (bundled on Android, system
  binary on Linux) and report an error on hosts without it.
- Native 320 kbps MP3 ranks first, then FLAC, M4A, OGG and OPUS. MP3 files
  below 320 kbps are never offered and nothing is transcoded, so a catalog
  that only has lower-bitrate MP3 is skipped. Every result row, album sheet
  and the album header shows the format and the file size; YouTube Music
  tracks have no size until downloaded.
- Every file embeds its title, artist, album, album artist, genre, year, track
  number and track total, the front cover and synced LRCLIB lyrics when
  available. Downloads run one at a time from a queue kept for the session: an
  album adds one item per track in order, and a running download never blocks
  the search or the download buttons, so more tracks and albums can be added
  while the queue works. A track that is already queued or downloading shows a
  small spinner in place of its download button; tapping a track that already
  finished queues it again.
- While the queue has items, a summary row under the search field shows the
  current position or the finished count and the number of failures, and opens
  the download queue sheet. Each row shows the cover, title, artist and album
  and its state: queued, downloading with a progress bar and bytes received,
  succeeded with its size, path and any warnings, failed with only the short
  plain reason, or cancelled. The technical output from yt-dlp or the server
  is written to the log.
- Failed and cancelled items have a Retry button; several can be retried one
  after another and join the queue in order. A queued item can be cancelled to
  remove it, and cancelling the downloading one deletes its partial file and
  moves on to the next item. When the queue becomes idle a single toast
  summarizes the outcome: downloaded, failed or cancelled.
- Album downloads save the tracks inside an `Artist - Album` folder
  (`Unknown Artist` when the album has no artist) under `Alloy`, while single
  tracks land directly in `Alloy`.
- The downloads folder can be chosen from Settings > Music and storage
  (Downloads section) or from the Fetch three-dot menu, which opens a sheet
  with a Download folder shortcut to that setting. Files still go into an
  `Alloy` subfolder inside the chosen folder; Android 10+ picks it through the
  system folder picker with a persisted storage access framework grant, so a
  removable SD card works without storage permissions, and Linux uses the
  plain directory picker. Releases without Fetch hide the setting.
- Downloads the audio to a temporary `.part` file with a progress bar, retries
  network timeouts twice with exponential backoff and checks the container
  header of the chosen format, so an HTML error page fails clearly instead of
  saving a broken file. Cancelling the downloading item deletes its partial
  file and the queue continues with the next one. Then it embeds the tags, the
  front cover and the original LRC with its timestamps. A failed cover or missing synced lyrics only add a warning; a
  failed metadata write keeps the audio and reports the partial success.
- Stages and tags the file in the app's temporary folder, then publishes it
  into the chosen downloads folder's `Alloy` subfolder (with the album folder
  when downloading an album), or the public `Downloads/Alloy` folder when no
  folder is chosen — the same place shared videos land — through MediaStore on
  Android 10+ and the user's Downloads folder on Linux. No transcoding;
  YouTube Music tracks are fetched with yt-dlp (bundled on Android, system
  binary on Linux) and keep its native M4A stream.

## Personalization and settings

- Settings hub: rows grouped in three sections — Preferences (appearance,
  language, audio), Library and data (music and storage, profile backup) and
  App (updates, privacy, about) — with each row's current value as subtitle.
- Appearance: hub with three sections. General is wired: app icon, accent color
  with one source at a time (fixed swatch, app icon colors, system colors, or
  the playing track's cover color, which is explained as taking the cover's
  main color and warns that repainting the app on song changes may slow
  animations; system colors keep the default accent until Material You is
  wired), icon pack, bottom bar order, search button in the
  bar, the destination the app opens on (and, for Library, the section it
  shows) and the colors of the active tab pill (app icon, accent or the
  playing track's cover color). Onboarding offers the same accent sources.
  New installs default the accent color to the app icon colors and the active
  tab pill and Home glow to the playing track's cover color; existing settings
  are kept.
  Home is wired too: the header glow follows either the app icon or the
  playing track's cover, and the sections it shows (quick access, mixes,
  recently played, most played, activity, statistics) are switched on or off
  and dragged into the order the Home screen follows. Widget is wired as
  well: the Android home-screen widget shows the current track's cover,
  title and artist with previous, play/pause and next
  controls (plus elapsed and total time when its switch is on), following its
  shape and background (cover color, blurred cover, dark or translucent): the
  bar paints the cover across the whole widget, the square shows it as a
  rounded square on the left and cover at the edge keeps it flush against the
  edge. Play button color (white or accent) and the cover, previous/next and
  time switches are configurable too. A title that does not fit scrolls
  sideways in a seamless loop while a track is playing (with the app's
  two-second hold and constant speed), and stays still when paused or when it
  fits. The screen previews it live in a wide
  bar and a square (a sample track and demo cover while nothing plays), the
  widget adapts to its size on Android 12+: narrow sizes drop previous/next,
  low shapes keep the controls in a row so the time fits and tall squares
  stack them, and both widget and notification controls keep working after
  Android closes the app.
- Language: English and Spanish.
- Music and storage: scan/rescan, device scan, excluded folders, duplicates and
  not-listened cleanup; the web build also has a Downloads section to pick the
  audio downloads folder.
- Profile backup: export settings, excluded folders, playlists, favorites,
  listening history and the saved lyrics (with their cached translations) to a
  JSON file; import them on another device choosing the categories, with tracks
  matched in the new library and missing ones reported. Audio files are never
  included.
- Audio: equalizer and audio output selector.
- Privacy: no accounts, telemetry or tracking. The library and playback work
  offline; online lyrics (LRCLIB), lyrics translation (Google Translate) and
  the Fetch downloader (Internet Archive, Jamendo, Free Music Archive, Audius,
  Musopen, YouTube Music, iTunes Search and LRCLIB) are the only optional
  network features.
- About: version, licenses and project links.

## Platforms

- Android and Linux are first-class: both must build and run.
- iOS, macOS and Windows are not tested yet; they are kept buildable but do not
  block changes.

## Not built yet

- Jellyfin or other remote sources, animated/multi-color gradients, remote
  catalogs, profiles and gamification.
- Accounts, cloud sync and any kind of sync are out of scope.
