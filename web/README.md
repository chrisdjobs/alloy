# Alloy web

Static landing site for the Alloy app, built with Astro 7 and Tailwind CSS 4.

## Commands

Run from `web/`:

```sh
pnpm install      # or npm install
pnpm run dev      # dev server
pnpm run build    # sync features, type-check and build to dist/
pnpm run check    # type-check
```

## Content

- Feature cards: the `Landing data` table in [`../docs/features.md`](../docs/features.md).
  Edit that table, never the generated JSON by hand.
- Texts: `src/i18n/es.ts` and `src/i18n/en.ts`.
- Site URL, repo and download channels: `src/config/site.ts`.
- App → web inbox: `memory/web-notes.md` (gitignored).

## Deploy

`dist/` is a static site. Hosting is not decided yet (Cloudflare Pages, Vercel
or GitHub Pages).

## License

GPL-3.0. See [`../LICENSE`](../LICENSE).
