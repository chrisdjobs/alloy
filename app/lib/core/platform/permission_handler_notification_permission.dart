import 'package:alloy/core/platform/notification_permission.dart';
import 'package:permission_handler/permission_handler.dart';

/// [NotificationPermission] backed by `permission_handler` on Android.
final class PermissionHandlerNotificationPermission
    implements NotificationPermission {
  /// Creates the Android permission adapter.
  const new();

  @override
  Future<NotificationPermissionStatus> status() async {
    try {
      final status = await Permission.notification.status;
      if (status.isGranted) return NotificationPermissionStatus.granted;
      // Permanent denial is only reported by a request result; a plain status
      // check reports every denial the same way.
      return status.isPermanentlyDenied
          ? NotificationPermissionStatus.permanentlyDenied
          : NotificationPermissionStatus.denied;
    } on Exception {
      // A missing platform implementation must not block the onboarding.
      return NotificationPermissionStatus.denied;
    }
  }

  @override
  Future<NotificationPermissionStatus> request() async {
    try {
      final status = await Permission.notification.request();
      if (status.isGranted) return NotificationPermissionStatus.granted;
      // Only the request result carries permanent denial on Android; a status
      // check reports plain denial for every denied runtime permission.
      return status.isPermanentlyDenied
          ? NotificationPermissionStatus.permanentlyDenied
          : NotificationPermissionStatus.denied;
    } on Exception {
      // A missing platform implementation must not block the onboarding.
      return NotificationPermissionStatus.denied;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await openAppSettings();
    } on Exception {
      // Without a settings screen the onboarding just moves on.
    }
  }
}
