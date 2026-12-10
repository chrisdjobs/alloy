# Alloy

Open source, local-first music player for Android and Linux, built with Flutter.

Alloy plays the music you already own: pick one or more folders, scan them, and
the library lives in a local SQLite database. Dark, minimal UI with gradient
accents, one identity on every platform.

## Status

The v1 scope is complete and usable end to end on Android and Linux: pick a
folder, scan it, browse the library and play. The product definition is in
[`docs/spec.md`](docs/spec.md); what is still missing is listed under Features.

## Features

- **Local library** — folder scan with tag reading, a Drift (SQLite) catalog,
  embedded cover extraction with a disk cache, live scan progress and seven
  sort orders (title, date added, album, artist, duration).
- **Playback** — just_audio + audio_service on Android (notification and media
  session); media_kit + MPRIS on Linux. Play, pause, seek, next/previous,
  shuffle and three repeat modes.
- **Player** — mini-player over the navigation bar and a now-playing panel that
  expands from it with a tap or a drag: cover, waveform seek bar, embedded
  lyrics, queue controls and a gradient derived from the cover's dominant color.
- **Adaptive shell** — bottom navigation when compact, sidebar when wide; the
  panel expands inside the shell and settles drags with a spring.
- **Home and Discover** — recently added tracks, albums, generated mixes,
  library statistics, and a card deck that deals the library's own tracks. Most
  played, the activity chart and streaks are placeholder data until play
  history is recorded.
- **Personalization** — accent color, icon pack, language (English, Spanish)
  and gradient presets generated in code from one JSON preset.
- **Not built yet** — the v2 roadmap (favorites, playlists, equalizer, library
  statistics, online lyrics, metadata enrichment) and the backlog behind it
  (Jellyfin, downloads, home-screen widget); see the roadmap in
  [`docs/spec.md`](docs/spec.md).

## Fonts

Static TTFs are bundled in `assets/fonts/` and loaded from assets; the app
never downloads fonts at runtime.

- **Space Grotesk** (weights 500 and 700) — page titles, section headers and
  the now-playing track title. SIL Open Font License 1.1, from
  [Google Fonts](https://fonts.google.com/specimen/Space+Grotesk) (upstream:
  [floriankarsten/space-grotesk](https://github.com/floriankarsten/space-grotesk)).
- **Inter** (weights 400, 500 and 600) — body, subtitles, labels, buttons and
  captions. SIL Open Font License 1.1, from
  [Google Fonts](https://fonts.google.com/specimen/Inter) (upstream:
  [rsms/inter](https://github.com/rsms/inter)).

The license texts live in `assets/fonts/licenses/` and are registered with
Flutter's `LicenseRegistry`, so they appear on the app's license page.

## Requirements

- Flutter 3.50.x / Dart 3.14 (the toolchain used by the project)
- Android SDK for Android builds
- GTK 3 development headers, CMake, Ninja and Clang for Linux builds
- Python 3 with Pillow and numpy, only for the gradient tooling

## Setup

```sh
flutter pub get
dart run build_runner build
flutter gen-l10n
```

## Commands

```sh
flutter run -d linux                # run on Linux
flutter run -d <android-device-id> --flavor web   # run on Android
flutter test                        # unit and widget tests
flutter test --coverage             # tests plus coverage/lcov.info
flutter analyze                     # static analysis
dart format --set-exit-if-changed .
flutter build linux --release       # release bundle
flutter build apk --release --flavor store   # release APK (F-Droid/Play)
```

Android builds need a flavor: `web` (own updater, published on GitHub Releases)
or `store` (F-Droid and Play). Both share `com.dynamjobs.alloy`; see
`android/app/build.gradle.kts`.

Codegen (freezed, drift, riverpod) after changing annotated code:

```sh
dart run build_runner build
dart run build_runner watch       # keep regenerating while editing
```

Generated files are gitignored: run the generator after cloning and in CI.
After editing `.arb` files, run `flutter gen-l10n` (its output is committed).

## Tooling

Gradient presets (Home/Me glow, nav pill and launcher icon) are generated from
JSON by the Python scripts in `tools/gradients/`; see
[`tools/gradients/README.md`](tools/gradients/README.md). The install default is
the hand-made four-bar icon in `assets/icon/presets/default/`. `tools/visual/`
holds the emulator capture and hot-reload scripts used for visual review.

## Architecture

Pragmatic Clean Architecture, feature-first:

- `lib/app/` — bootstrap, router, theme, shell
- `lib/core/` — shared primitives (`Result`, `Failure`, logger, platform info)
- `lib/shared/` — design tokens, gradients, reusable widgets
- `lib/features/<feature>/{domain,data,presentation}` — one folder per feature
  (`home`, `discover`, `library`, `player`, `settings`, `favorites`)

Layers point inward: `presentation -> domain <- data`. A feature may import
another feature's `domain` only. `domain` is pure Dart. Platform differences
live behind domain interfaces and are wired once in `app/bootstrap`. The rules
are documented in [`AGENTS.md`](AGENTS.md) and enforced by
`test/architecture_test.dart`.

Tests use fakes (playback engine, folder picker, permissions, file tags) and
in-memory SQLite; they never touch real files, network or time.

## Continuous integration

[`../.github/workflows/ci.yaml`](../.github/workflows/ci.yaml) runs on pushes
and pull requests to `main` that touch `app/`:

- format check, `flutter analyze` and `flutter test` (which includes the
  architecture rules)
- release builds for Linux and the Android APK, uploaded as artifacts

Generated code is not committed, so every job runs `build_runner` first.

## Releases

[`../.github/workflows/release.yml`](../.github/workflows/release.yml) runs on
every `v*` tag: it checks that the tag matches the version in `pubspec.yaml`,
runs the checks, builds the signed `web` APKs (per-ABI version codes), writes
`latest.json` and publishes a GitHub Release. To cut one:

```sh
./tools/release.sh 1.0.1
```

It refuses to tag unless the tree is clean, `pubspec.yaml` says `1.0.1`, the
version has a section in [`../docs/CHANGELOG.md`](../docs/CHANGELOG.md) and the
tag is new. Flavors and per-ABI version codes live in
[`android/app/build.gradle.kts`](android/app/build.gradle.kts); the signing
keystore comes from the repository secrets.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md).

## License

GPL-3.0. See [`LICENSE`](LICENSE).
