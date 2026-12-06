# AGENTS.md — monorepo

This repository is a monorepo. `app/` holds the Flutter app; `web/` will be
added later.

## Working directory

- Run every Flutter/Dart command from `app/`: `cd app && flutter pub get`,
  `flutter analyze`, `flutter test`, `dart run build_runner ...`.
- Read [`app/AGENTS.md`](app/AGENTS.md) before touching the app. It holds the
  architecture rules, conventions and the Verify steps for Flutter work.
- Start OpenCode from `app/` when working on Flutter, so it discovers
  `app/.opencode/skills`. Root `.opencode/` only holds the generated index.

## Feature documentation

- When a feature is added or changed in `app/`, update
  [`docs/features.md`](docs/features.md) and [`docs/CHANGELOG.md`](docs/CHANGELOG.md).
  The future web app is generated from these shared docs.
- Do not edit, delete or commit `.opencode/index`: it is generated and
  gitignored.
