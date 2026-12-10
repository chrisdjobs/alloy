import 'dart:ui';

import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/dart_io_file_downloader.dart';
import 'package:alloy/features/updater/data/flutter_local_notifications_update_notifier.dart';
import 'package:alloy/features/updater/data/shared_preferences_update_notification_store.dart';
import 'package:alloy/features/updater/data/web_update_service.dart';
import 'package:alloy/features/updater/domain/update_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:workmanager/workmanager.dart';

/// Unique name of the daily update check in WorkManager.
const String updateCheckTaskName = 'alloy.update-check';

/// Entry point of the background isolate that runs the daily check.
///
/// WorkManager starts a headless Flutter engine for it. The registrant is
/// initialized inside the task because this isolate never runs `bootstrap`:
/// `package_info_plus`, `device_info_plus`, `shared_preferences` and the
/// notification plugin must all be bound before they are used.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != updateCheckTaskName) return true;
    DartPluginRegistrant.ensureInitialized();
    try {
      await checkForUpdateInBackground();
    } on Object catch (error, stackTrace) {
      // A failed day must not stop the next run: log and report success.
      Logger.error(
        'The background update check failed',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
    return true;
  });
}

/// Runs one silent check and posts at most one notification per release.
///
/// It reuses the foreground service and never downloads anything: the listener
/// decides from the app. A missing network, a broken manifest or an unreadable
/// version stays silent; there is no error notification.
Future<bool> checkForUpdateInBackground() async {
  final store = SharedPreferencesUpdateNotificationStore();
  if (!await store.notificationsEnabled()) return false;
  final client = http.Client();
  try {
    final service = WebUpdateService(
      client: client,
      downloader: DartIoFileDownloader(client: client),
    );
    final manifest = (await service.fetchManifest()).valueOrNull;
    if (manifest == null) return false;
    final installed = (await service.installedVersionCode()).valueOrNull;
    if (installed == null) return false;
    return await notifyAboutNewRelease(
      manifest: manifest,
      installedVersionCode: installed,
      store: store,
      notify: FlutterLocalNotificationsUpdateNotifier().show,
    );
  } finally {
    client.close();
  }
}
