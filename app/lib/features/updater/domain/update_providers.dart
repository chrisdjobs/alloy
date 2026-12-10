import 'package:alloy/core/platform/notification_permission.dart';
import 'package:alloy/features/updater/domain/update_config.dart';
import 'package:alloy/features/updater/domain/update_notification_presenter.dart';
import 'package:alloy/features/updater/domain/update_notification_scheduler.dart';
import 'package:alloy/features/updater/domain/update_notifications.dart';
import 'package:alloy/features/updater/domain/update_service.dart';
import 'package:alloy/features/updater/domain/update_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether this build shows and runs the in-app updater.
///
/// Bootstrap narrows [updaterEnabled] to Android: installing an APK is an
/// Android API and no other host has it.
final updaterEnabledProvider = Provider<bool>((ref) => updaterEnabled);

/// Update service; bootstrap overrides it with the HTTP implementation.
final updateServiceProvider = Provider<UpdateService>((ref) {
  throw UnimplementedError(
    'updateServiceProvider must be overridden during bootstrap',
  );
});

/// Persisted check timestamp and postponed version.
final updateStateStoreProvider = Provider<UpdateStateStore>((ref) {
  throw UnimplementedError(
    'updateStateStoreProvider must be overridden during bootstrap',
  );
});

/// Remembers the last announced release and the notification choice.
final updateNotificationStoreProvider = Provider<UpdateNotificationStore>((
  ref,
) {
  throw UnimplementedError(
    'updateNotificationStoreProvider must be overridden during bootstrap',
  );
});

/// Periodic background check; the no-op fallback covers non-Android hosts.
final updateNotificationSchedulerProvider =
    Provider<UpdateNotificationScheduler>((ref) {
      return const NoopUpdateNotificationScheduler();
    });

/// Posts the update notification and reports taps.
final updateNotificationPresenterProvider =
    Provider<UpdateNotificationPresenter>((ref) {
      return const NoopUpdateNotificationPresenter();
    });

/// Permission the background notification needs on Android 13+.
///
/// Bootstrap overrides it with the same adapter the onboarding uses; hosts
/// without a runtime notification permission keep the granted fallback.
final updateNotificationPermissionProvider = Provider<NotificationPermission>(
  (ref) => const GrantedNotificationPermission(),
);

/// Asks the shell to open the update dialog.
///
/// Each request increments the counter, so a notification tap that arrives
/// while the app is running reaches the listener even when the dialog already
/// closed once. The cold start path checks the notification launch details
/// itself.
final updateLaunchRequestProvider = NotifierProvider<UpdateLaunchRequest, int>(
  UpdateLaunchRequest.new,
);

/// Counter behind [updateLaunchRequestProvider].
final class UpdateLaunchRequest extends Notifier<int> {
  @override
  int build() => 0;

  /// Requests one opening of the update dialog.
  void request() => state++;
}
