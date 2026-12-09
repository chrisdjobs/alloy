# App screenshots

Real captures used by the landing mockups. `PhoneFrame.astro` imports them with
`import.meta.glob`, so dropping a file with one of these names is enough: no
code changes.

## Files

| File              | Screen                                 | Used in                     |
| ----------------- | -------------------------------------- | --------------------------- |
| `app.png`         | App screenshot (representative)        | Hero                        |
| `library.png`     | Library: tracks, albums and artists    | "Library" showcase          |
| `now_playing.png` | Full now-playing screen with lyrics    | "Player" showcase           |
| `discover.png`    | Discover: card deck with 30s previews  | "Discover and share"        |
| `home.png`        | Home: recent, mixes and statistics     | Unused (available reserve)  |

## Requirements

- **Ratio 9:20, portrait (720×1600).** The frame uses the width and height of
  the imported image as its `aspect-ratio` and shows the screenshot with
  `object-fit: contain`, so the capture is never cropped: the bottom navigation
  bar and controls stay visible. All five files share the same ratio, which
  keeps every frame at the same height.
- Keep the frame generic: the mockup is a CSS phone, not a device portrait.
- No visible status bar, notifications, account names or personal data. Review
  the capture before committing it.

## How to replace one

1. Export the new capture as PNG (or JPG/WebP/AVIF) at 720×1600 (9:16).
2. Save it in this folder using the same file name (`app.png`, `library.png`,
   `now_playing.png`, `discover.png` or `home.png`).
3. Run `pnpm run check` and `pnpm run build` from `web/`.

If a file is missing, `PhoneFrame` renders the TBD placeholder again and the
build keeps working. To use `home.png` somewhere, edit the screenshot name in
`Landing.astro` / `Hero.astro` (there is no copy change involved).
