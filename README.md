# Alloy

Open source, local-first music player: pick the folders you already own, scan
them, and keep the library in a local SQLite database. Dark, minimal UI with
gradient accents. Android and Linux first.

Flutter app: [`app/`](app/).

## Repository layout

This is a monorepo:

- `app/` — the Flutter app (Android and Linux first).
- `web/` — the web app, added later (not created yet).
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

- [App README](app/README.md)
- [Contributing](app/CONTRIBUTING.md)
- [Feature list](docs/features.md)
- [Changelog](docs/CHANGELOG.md)
- [License](LICENSE)
