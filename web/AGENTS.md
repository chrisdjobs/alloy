# AGENTS.md — Web (Astro + Tailwind)

Product spec: `../app/docs/spec.md`. Feature source: `../docs/features.md` (the
`Landing data` table). Read both before planning or coding.

## Memory protocol

- Start of session: read `memory/web-notes.md` (inbox of app changes) and
  `memory/plan.md`. Delete the notes you resolve.
- `memory/` is gitignored: no secrets, no code dumps.

## Verify (run all, in order, before calling any step done)

1. `pnpm run check`
2. `pnpm run build`

Use the package manager the repo already uses (pnpm here; `npm run ...` works
too). `dev` is long-running: do not leave it alive. Run `build` only when the
plan or the user asks. If a script is missing, say so and propose adding it in
the plan.

## Project-specific

- Framework: Astro 7, static output, no UI framework.
- Styling: Tailwind CSS 4 via `@tailwindcss/vite`. No other CSS system.
- TypeScript is pinned to 6: `astro check` does not support TypeScript 7 yet.
- Content: es (default, `/`) and en (`/en/`) in `src/i18n/{es,en}.ts`;
  components never hardcode copy.
- Features: generated at build from `../docs/features.md` by
  `scripts/sync-features.mjs` into `src/data/features.json`. Do not edit the
  JSON by hand.
- Downloads: `src/config/site.ts`; activating a channel is one edit there.
- Assets: TBD placeholders keep a fixed size until the real asset exists. The
  app icon is the only copied brand asset.
- Deploy target: TBD (static hosting).

## Conventions

- TypeScript strict. No `any`: use `unknown` and narrow. No `@ts-ignore`
  without a comment saying why.
- Ship zero JS by default: add client-side code only when interaction truly
  needs it.
- Content lives in `src/i18n`; components receive data as props.
- Keep the site honest: only describe features that exist in `docs/features.md`
  with status `released`. If data is missing, render a visible TBD placeholder;
  never invent copy.
- Accessibility: visible focus, colour contrast, `prefers-reduced-motion`,
  semantic HTML. The FAQ uses `<details>`.
- No new dependencies unless the plan says so. Never edit the lockfile by hand.
- Do not leave `console.log` in committed code.
- Never copy names, logos, icons or images from `memory/reference/` (the Tymp
  screenshot): inspiration only.

## Tests

- No test runner configured yet. Do not add one unless asked.

## Lessons (add a rule here every time the agent fails the same way twice)

- (empty)
