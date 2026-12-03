/// Result of asking for permission to post notifications.
enum NotificationPermissionStatus {
  /// The app may post notifications.
  granted,

  /// The user declined, now or before; asking again shows the prompt on the
  /// next opportunity.
  denied,

  /// The system will not show the prompt again; only the app settings can
  /// turn the permission back on.
  permanentlyDenied,
}

/// Asks for permission to post notifications.
///
/// Android asks for it at runtime; desktop and the other platforms post none
/// that need a permission, so [GrantedNotificationPermission] answers for them.
abstract interface class NotificationPermission {
  /// Current status, without prompting the user.
  Future<NotificationPermissionStatus> status();

  /// Requests access and returns the resulting status.
  Future<NotificationPermissionStatus> request();

  /// Opens the system settings of the app, where a permanently denied
  /// permission can be turned back on.
  Future<void> openSettings();
}

/// Permission that needs no runtime prompt, used outside Android.
final class GrantedNotificationPermission implements NotificationPermission {
  /// Creates a permission that always reports granted.
  const new();

  @override
  Future<NotificationPermissionStatus> status() async =>
      NotificationPermissionStatus.granted;

  @override
  Future<NotificationPermissionStatus> request() async =>
      NotificationPermissionStatus.granted;

  @override
  Future<void> openSettings() async {}
}
