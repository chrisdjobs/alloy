import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/notification_permission.dart';
import 'package:alloy/features/updater/domain/update_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'update_notifications_notifier.g.dart';

/// Whether the daily background check may post an update notification.
///
/// Enabling asks for the Android notification permission first: the system
/// dialog only makes sense in response to the switch, and the stored value
/// stays off when the user declines, so the UI never promises an alert the
/// system would drop.
@Riverpod(keepAlive: true)
class UpdateNotifications extends _$UpdateNotifications {
  @override
  Future<bool> build() {
    return ref.watch(updateNotificationStoreProvider).notificationsEnabled();
  }

  /// Turns the daily check on or off and returns the stored value.
  Future<bool> setEnabled(bool enabled) async {
    final store = ref.read(updateNotificationStoreProvider);
    final scheduler = ref.read(updateNotificationSchedulerProvider);
    if (!enabled) {
      await store.setNotificationsEnabled(false);
      await _run(scheduler.cancel);
      state = const AsyncData(false);
      return false;
    }
    final permission = ref.read(updateNotificationPermissionProvider);
    if (await permission.status() != NotificationPermissionStatus.granted) {
      final result = await permission.request();
      if (result != NotificationPermissionStatus.granted) {
        await store.setNotificationsEnabled(false);
        state = const AsyncData(false);
        return false;
      }
    }
    await store.setNotificationsEnabled(true);
    await _run(scheduler.ensureRegistered);
    state = const AsyncData(true);
    return true;
  }

  /// Runs a scheduler call without letting a host error escape the UI.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not update the background check schedule',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
  }
}
