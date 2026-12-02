/// Result of asking for permission to post notifications.
enum NotificationPermissionStatus {
  /// The app may post notifications.
  granted,

  /// The user declined, now or before; the android settings can change it.
  denied,
}

/// Asks for permission to post notifications.
///
/// Android asks for it at runtime; desktop and the other platforms post none
/// that need a permission, so [GrantedNotificationPermission] answers for them.
abstract interface class NotificationPermission {
  /// Requests access and returns the resulting status.
  Future<NotificationPermissionStatus> request();
}

/// Permission that needs no runtime prompt, used outside Android.
final class GrantedNotificationPermission implements NotificationPermission {
  /// Creates a permission that always reports granted.
  const new();

  @override
  Future<NotificationPermissionStatus> request() async =>
      NotificationPermissionStatus.granted;
}
