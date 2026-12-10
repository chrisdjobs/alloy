import 'package:alloy/features/updater/domain/update_manifest.dart';

/// What the background update check remembers between runs.
abstract interface class UpdateNotificationStore {
  /// Base version code of the release announced last, if any.
  Future<int?> lastNotifiedVersionCode();

  /// Remembers [versionCode] as the last release announced.
  Future<void> setLastNotifiedVersionCode(int versionCode);

  /// Whether the user allows the background check to notify.
  Future<bool> notificationsEnabled();

  /// Stores the user's choice for the background check.
  Future<void> setNotificationsEnabled(bool enabled);
}

/// Announces [manifest] at most once per release.
///
/// The check mirrors the in-app updater: only a base version code above the
/// installed one counts, so the ABI digit of the installed APK is ignored. The
/// last announced base version survives restarts, so reopening the app or
/// running the task on consecutive days does not repeat the notification. A
/// newer release resets the gate.
///
/// Returns whether [notify] ran.
Future<bool> notifyAboutNewRelease({
  required UpdateManifest manifest,
  required int installedVersionCode,
  required UpdateNotificationStore store,
  required Future<void> Function(UpdateManifest manifest) notify,
}) async {
  if (!isNewerThanInstalled(manifest, installedVersionCode)) return false;
  final last = await store.lastNotifiedVersionCode();
  if (last != null && manifest.versionCode <= last) return false;
  await notify(manifest);
  await store.setLastNotifiedVersionCode(manifest.versionCode);
  return true;
}
