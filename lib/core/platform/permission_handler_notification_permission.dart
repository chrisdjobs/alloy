import 'package:alloy/core/platform/notification_permission.dart';
import 'package:permission_handler/permission_handler.dart';

/// [NotificationPermission] backed by `permission_handler` on Android.
final class PermissionHandlerNotificationPermission
    implements NotificationPermission {
  /// Creates the Android permission adapter.
  const new();

  @override
  Future<NotificationPermissionStatus> request() async {
    try {
      final status = await Permission.notification.request();
      return status.isGranted
          ? NotificationPermissionStatus.granted
          : NotificationPermissionStatus.denied;
    } on Exception {
      // A missing platform implementation must not block the onboarding.
      return NotificationPermissionStatus.denied;
    }
  }
}
