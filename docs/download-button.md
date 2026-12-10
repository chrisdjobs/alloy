# Download button

The download section of the landing site (`web/`) offers the signed APK from
the latest GitHub release. The server renders a plain link to
`https://github.com/chrisdjobs/alloy/releases/latest`; when JavaScript runs, the
link is upgraded to the exact APK for the visitor's device.

## Files

| File | Role |
| --- | --- |
| `web/src/components/ApkDownload.astro` | Markup, no-JS fallback, status region and manual version list |
| `web/src/scripts/apk-download-button.ts` | Android check, ABI detection, release fetch/cache, DOM updates |
| `web/src/scripts/download.ts` | Pure helpers: hint mapping, asset selection, payload parsing |
| `web/src/config/site.ts` | Repo/release URLs; `downloads.apk` enables the channel |
| `web/src/i18n/{es,en}.ts` | Visible copy for both locales |
| `web/tests/download.test.ts` | Unit tests for the pure helpers |

## Flow

1. **Server (no JS).** The button is a real `<a>` pointing at
   `…/releases/latest`. "Otras versiones" opens a `<details>` with a link to the
   full releases page. This is also the final fallback for every error below.
2. **Not Android.** `navigator.userAgentData.platform` or `navigator.userAgent`
   is checked first. Outside Android the page explains that the app is
   Android-only, relabels the button "Ver la página del release", and hides the
   APK list and the unknown-sources note. No API request is made.
3. **Android.** ABI detection and the release request run in parallel.
4. **Success.** The button href becomes the asset's `browser_download_url` and
   its label becomes `Descargar <tag> (<abi>)` (`Download …` in English). The
   status line reports the detection result.
5. **Missing asset.** If the release does not contain the detected ABI, the
   button points at the release page and the status says so.

The button is full width and the status line has a reserved min-height, so
resolving the release does not shift the layout. The status `<p>` is an
`aria-live="polite"` region; the button keeps the site focus ring.

## ABI detection

`navigator.userAgentData.getHighEntropyValues(["architecture", "bitness"])` is
Chromium-only. The mapping:

| `architecture` | `bitness` | ABI |
| --- | --- | --- |
| `arm` | `32` | `armeabi-v7a` |
| `arm` | anything else / missing | `arm64-v8a` |
| `x86` | anything | `x86_64` |
| missing, rejected or unexpected | — | `arm64-v8a` (default) |

When the default is used the status reads "No pudimos detectar tu dispositivo,
mostramos la versión para la mayoría de móviles (arm64)." (English equivalent in
`en.ts`). The whole detection runs inside `try/catch`.

## Release request and cache

- Endpoint: `GET https://api.github.com/repos/chrisdjobs/alloy/releases/latest`.
  The GitHub REST API sends CORS headers; do **not** scrape
  `github.com/.../releases/download` from `fetch`, it is not a CORS endpoint.
- The parsed result is cached in `sessionStorage` under `alloy:latest-release`
  for 10 minutes. Only successful responses are cached.
- Unauthenticated GitHub API limit: **60 requests per hour per IP**. Caching,
  fetching only on Android and falling back on failure keep the button usable
  within that budget. On any non-2xx response (including 403 rate limiting),
  network error or malformed payload, the button stays on the release page and
  the status line says the lookup failed.

## Asset naming dependency

The release workflow must keep uploading three APKs per release named:

```
alloy-<versionName>-<abi>.apk
```

with the exact ABI strings `armeabi-v7a`, `arm64-v8a` and `x86_64`. Selection is
a suffix match (`-<abi>.apk`); `latest.json` and any other asset are ignored.
`web/tests/download.test.ts` covers the suffix rule, a release missing the
detected ABI and malformed payloads. If the naming changes, update
`apkAbiFromName` / `pickApkAsset` in `web/src/scripts/download.ts` and the tests
in the same change.

## Manual testing

Run `pnpm run dev` in `web/` and open `http://localhost:4321/?lang=es`.

- **Android + ABI.** The dev server runs on a desktop, so shim the API in the
  DevTools console and re-run the entry point (the page script already ran):

  ```js
  Object.defineProperty(navigator, 'userAgentData', {
    configurable: true,
    get: () => ({
      platform: 'Android',
      getHighEntropyValues: async () => ({ architecture: 'arm', bitness: '32' }),
    }),
  });
  const { initApkDownload } = await import(
    '/src/scripts/apk-download-button.ts?t=' + Date.now()
  );
  initApkDownload();
  ```

  Change `bitness` to `64` for `arm64-v8a`, or use
  `{ architecture: 'x86' }` for `x86_64`. This path is dev-only (in production
  the module name is hashed). Chrome's device toolbar emulates the UA string,
  not these hints; for a production check use an Android phone or
  `addInitScript` in Playwright. Reload to drop the shim.

- **Default ABI.** With `platform: 'Android'` shimmed, make
  `getHighEntropyValues` throw (or return `{}`): the button must still resolve to
  `arm64-v8a` and the status must say that the device could not be detected.
  Without any shim on a desktop the page shows the Android-only message instead.

- **API failure / rate limit.** DevTools → Network → block
  `https://api.github.com/**` (or go offline) and reload. The button must stay
  on the release page and show the failure note.

- **Cache.** After a successful load, inspect Session Storage → key
  `alloy:latest-release`. Reload with the API blocked within 10 minutes: the
  button still resolves from cache. Clear the key (or the tab) to force a fetch.

- **No JS.** Disable JavaScript and reload: the button must link to the release
  page and "Otras versiones" must offer the releases list.

- **Tests and build.** `pnpm run test`, `pnpm run check`, `pnpm run build`.
