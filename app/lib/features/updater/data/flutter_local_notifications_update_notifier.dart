import 'dart:ui';

import 'package:alloy/features/updater/domain/update_manifest.dart';
import 'package:alloy/features/updater/domain/update_notification_presenter.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// [UpdateNotificationPresenter] backed by `flutter_local_notifications`.
///
/// The update alert has its own low-key channel: one entry in the notification
/// shade, no heads-up popup and no vibration. The channel name is fixed to
/// `Actualizaciones` so the system settings entry stays recognizable.
final class FlutterLocalNotificationsUpdateNotifier
    implements UpdateNotificationPresenter {
  /// Creates the presenter; [plugin] exists for tests.
  new({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Identifier of the notification channel.
  static const channelId = 'updates';

  /// Name shown in the Android notification settings.
  static const channelName = 'Actualizaciones';

  /// Payload that marks a tap as an update alert.
  static const payload = 'update';

  /// Monochrome silhouette the status bar paints; the plugin resolves it by
  /// name, so it must stay a `drawable` resource.
  static const _smallIcon = 'ic_stat_alloy';

  /// Colored logo shown in the notification shade. Without it Android leaves
  /// the large-icon slot empty and only draws the tiny status icon.
  static const _largeIcon = 'notification_large';

  static const _notificationId = 2001;

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize({required void Function() onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_smallIcon),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == payload) onTap();
      },
    );
  }

  @override
  Future<bool> launchedFromNotification() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return false;
    return details.notificationResponse?.payload == payload;
  }

  @override
  Future<void> show(UpdateManifest manifest) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final l10n = _localizations();
    final channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: l10n.updatesNotificationChannelDescription,
      enableVibration: false,
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(channel);
    await _plugin.show(
      id: _notificationId,
      title: l10n.updatesNotificationTitle,
      body: l10n.updatesNotificationBody(manifest.versionName),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          enableVibration: false,
          largeIcon: const DrawableResourceAndroidBitmap(_largeIcon),
        ),
      ),
      payload: payload,
    );
  }

  /// Copy in the device language; the background isolate cannot read the
  /// in-app language override, so it falls back to English for any other
  /// language.
  AppLocalizations _localizations() {
    final locale = PlatformDispatcher.instance.locale;
    final supported = AppLocalizations.supportedLocales.any(
      (candidate) => candidate.languageCode == locale.languageCode,
    );
    return lookupAppLocalizations(
      supported ? Locale(locale.languageCode) : const Locale('en'),
    );
  }
}
