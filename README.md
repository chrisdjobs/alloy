# Alloy

Open source, local-first music player: pick the folders you already own, scan
them, and keep the library in a local SQLite database. Dark, minimal UI with
gradient accents. Android and Linux first.

Releases (signed APKs):
[github.com/chrisdjobs/alloy/releases](https://github.com/chrisdjobs/alloy/releases).

Flutter app: [`app/`](app/).

## Repository layout

This is a monorepo:

- `app/` — the Flutter app (Android and Linux first).
- `web/` — the Astro landing site.
- `docs/` — shared project documentation: [features](docs/features.md) and
  [changelog](docs/CHANGELOG.md).
- `.github/` — CI for the Flutter app.
- `.opencode/` — generated agent index (ignored by Git).

## Run the app

```sh
cd app
flutter pub get
flutter run
```

Run every Flutter command from `app/`.

## Documentation

- [Releases](https://github.com/chrisdjobs/alloy/releases)
- [App README](app/README.md)
- [Contributing](app/CONTRIBUTING.md)
- [Feature list](docs/features.md)
- [Changelog](docs/CHANGELOG.md)
- [Download button](docs/download-button.md)
- [License](LICENSE)
