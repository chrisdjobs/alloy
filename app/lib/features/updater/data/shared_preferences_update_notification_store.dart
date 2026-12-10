import 'package:alloy/core/logger.dart';
import 'package:alloy/features/updater/domain/update_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [UpdateNotificationStore] backed by `shared_preferences`.
///
/// The async API is used on purpose: the foreground isolate, the background
/// worker and the settings switch read and write the same file, and the
/// classic cached API would hand each isolate a stale copy. The defaults keep
/// the daily check on until the user turns it off; a storage failure never
/// turns a silent background task into a crash.
final class SharedPreferencesUpdateNotificationStore
    implements UpdateNotificationStore {
  /// Creates the store; [preferences] exists for tests.
  new({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _lastNotifiedKey = 'updater.last_notified_version';
  static const _enabledKey = 'updater.notifications_enabled';

  final SharedPreferencesAsync _preferences;

  @override
  Future<int?> lastNotifiedVersionCode() async {
    try {
      return await _preferences.getInt(_lastNotifiedKey);
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not read the last notified version',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
      return null;
    }
  }

  @override
  Future<void> setLastNotifiedVersionCode(int versionCode) async {
    try {
      await _preferences.setInt(_lastNotifiedKey, versionCode);
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not remember the notified version',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
  }

  @override
  Future<bool> notificationsEnabled() async {
    try {
      return await _preferences.getBool(_enabledKey) ?? true;
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not read the update notification setting',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
      return true;
    }
  }

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {
    try {
      await _preferences.setBool(_enabledKey, enabled);
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not store the update notification setting',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
  }
}
