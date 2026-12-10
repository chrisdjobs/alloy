import 'package:alloy/features/updater/domain/update_manifest.dart';

/// Posts the "new version available" notification and reports taps.
abstract interface class UpdateNotificationPresenter {
  /// Prepares the notification system of the foreground isolate.
  ///
  /// [onTap] runs when the user taps the update notification while the app is
  /// already running. A launch from a tap is reported by
  /// [launchedFromNotification] instead.
  Future<void> initialize({required void Function() onTap});

  /// Whether this launch comes from tapping the update notification.
  Future<bool> launchedFromNotification();

  /// Posts the notification for [manifest].
  Future<void> show(UpdateManifest manifest);
}

/// Presenter used where notifications cannot be posted.
final class NoopUpdateNotificationPresenter
    implements UpdateNotificationPresenter {
  /// Creates the no-op presenter.
  const new();

  @override
  Future<void> initialize({required void Function() onTap}) async {}

  @override
  Future<bool> launchedFromNotification() async => false;

  @override
  Future<void> show(UpdateManifest manifest) async {}
}
