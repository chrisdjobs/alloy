/// URL of the release manifest published by
/// `.github/workflows/release.yml` on every `v*` tag.
///
/// GitHub resolves `latest` to the newest release that is neither a draft nor
/// a pre-release, so the URL stays the same across versions.
const String updateManifestUrl =
    'https://github.com/chrisdjobs/alloy/releases/latest/download/latest.json';

/// Whether this build carries the in-app updater.
///
/// Only the `web` flavor release passes
/// `--dart-define=UPDATER_ENABLED=true`. The store flavor and every other
/// build compile with the flag off, so no updater code runs or shows up in
/// their UI.
const bool updaterEnabled = bool.fromEnvironment('UPDATER_ENABLED');
