/// Whether this build shows the lossless downloader.
///
/// Only the `web` flavor release passes
/// `--dart-define=LOSSLESS_DOWNLOADER_ENABLED=true`. The store flavor and every
/// other build compile with the flag off, so the tab, its route and the
/// downloader screen never show up in their UI.
const bool losslessDownloaderEnabled = bool.fromEnvironment(
  'LOSSLESS_DOWNLOADER_ENABLED',
);
