import 'package:alloy/core/platform/toast_presenter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows messages with the host toast when it exists.
final toastPresenterProvider = Provider<ToastPresenter>(
  (ref) => const UnsupportedToastPresenter(),
);

/// One transient app message, sent to the host toast or the in-app fallback.
///
/// Take it with [AppToast.of] before an await that may remove the widget (a
/// hidden track leaves the library list) and call [show] when the work ends.
final class AppToast {
  /// Reads the presenter and the messenger that [context] belongs to.
  factory of(BuildContext context, WidgetRef ref) => AppToast._(
    ref.read(toastPresenterProvider),
    ScaffoldMessenger.maybeOf(context),
  );

  /// Message sent from code with no widget tree, such as a native entry point.
  factory fromPresenter(ToastPresenter presenter) =>
      AppToast._(presenter, null);

  new _(this._presenter, this._messenger);

  final ToastPresenter _presenter;
  final ScaffoldMessengerState? _messenger;

  /// Shows [message], preferring the host toast.
  ///
  /// Hosts without a toast (Linux, tests) fall back to a snackbar; the previous
  /// fallback is hidden so messages do not queue up.
  Future<void> show(String message) async {
    if (await _presenter.show(message)) return;
    final messenger = _messenger;
    if (messenger == null || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
