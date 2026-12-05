import 'package:flutter/services.dart';

/// Shows a short message with the host's own toast.
///
/// Kept behind an interface because desktop hosts and tests have no toast;
/// `AppToast` falls back to the in-app notice when this answers `false`.
abstract interface class ToastPresenter {
  /// Shows [message] and returns whether the host displayed it.
  Future<bool> show(String message);
}

/// [ToastPresenter] for hosts without a native toast and for tests.
final class UnsupportedToastPresenter implements ToastPresenter {
  /// Creates the unsupported presenter.
  const new();

  @override
  Future<bool> show(String message) async => false;
}

/// [ToastPresenter] backed by the `com.dynamjobs.alloy/toast` channel.
///
/// Android 12+ draws the toast as a rounded dark pill with the app icon, the
/// same confirmation the system shows for its own actions.
final class MethodChannelToastPresenter implements ToastPresenter {
  /// Creates the channel presenter.
  const new();

  static const _channel = MethodChannel('com.dynamjobs.alloy/toast');

  @override
  Future<bool> show(String message) async {
    try {
      await _channel.invokeMethod<void>('showToast', {'message': message});
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
