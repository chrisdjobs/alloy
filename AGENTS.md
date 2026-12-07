# AGENTS.md — monorepo

This repository is a monorepo. `app/` holds the Flutter app; `web/` holds the
Astro landing site.

## Working directory

- Run every Flutter/Dart command from `app/`: `cd app && flutter pub get`,
  `flutter analyze`, `flutter test`, `dart run build_runner ...`.
- Read [`app/AGENTS.md`](app/AGENTS.md) before touching the app. It holds the
  architecture rules, conventions and the Verify steps for Flutter work.
- Run every web command from `web/`: `pnpm install`, `pnpm run dev`,
  `pnpm run build`, `pnpm run check`. Read [`web/AGENTS.md`](web/AGENTS.md).
- Start OpenCode from `app/` when working on Flutter, so it discovers
  `app/.opencode/skills`. Root `.opencode/` only holds the generated index.

## App → web flow

- Work on the app in `app/` never edits `web/`.
- When a user-visible feature is added or changed in `app/`:
  1. Update [`docs/features.md`](docs/features.md) (including the `Landing data`
     table) and [`docs/CHANGELOG.md`](docs/CHANGELOG.md).
  2. Append ONE line to `web/memory/web-notes.md` with the date and what
     changed (for example: a screen changed and its screenshot must be renewed).
  3. Do not open or edit anything else in `web/`.
- A web session starts by reading `web/memory/web-notes.md` and deletes the
  lines it resolves.
- Not automated: marketing copy, screenshots and design decisions are requested
  by the human. Notes are reminders, not orders.

## Feature documentation

- When a feature is added or changed in `app/`, update
  [`docs/features.md`](docs/features.md) and [`docs/CHANGELOG.md`](docs/CHANGELOG.md).
  The web app is generated from these shared docs.
- Do not edit, delete or commit `.opencode/index`: it is generated and
  gitignored.
