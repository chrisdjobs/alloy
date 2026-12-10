import 'package:alloy/features/updater/data/background_update_check.dart';
import 'package:alloy/features/updater/domain/update_notification_scheduler.dart';
import 'package:workmanager/workmanager.dart';

/// [UpdateNotificationScheduler] backed by Android WorkManager.
///
/// The work only needs a working connection: it reads a small JSON file and
/// posts a notification, so charging and idle constraints would only delay it.
/// `update` keeps an existing registration in place and refreshes its
/// parameters instead of resetting the 24-hour window on every app start.
final class WorkmanagerUpdateNotificationScheduler
    implements UpdateNotificationScheduler {
  /// Creates the scheduler.
  const new();

  @override
  Future<void> ensureRegistered() async {
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      updateCheckTaskName,
      updateCheckTaskName,
      frequency: const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  @override
  Future<void> cancel() {
    return Workmanager().cancelByUniqueName(updateCheckTaskName);
  }
}
