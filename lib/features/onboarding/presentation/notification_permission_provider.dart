import 'package:alloy/core/platform/notification_permission.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Permission asked by the notification step of the onboarding.
///
/// Bootstrap overrides it on Android; the granted fallback covers the hosts
/// where notifications need no runtime permission.
final notificationPermissionProvider = Provider<NotificationPermission>((ref) {
  return const GrantedNotificationPermission();
});
