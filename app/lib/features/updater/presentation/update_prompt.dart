import 'dart:async';

import 'package:alloy/core/logger.dart';
import 'package:alloy/features/updater/domain/update_providers.dart';
import 'package:alloy/features/updater/presentation/update_dialog.dart';
import 'package:alloy/features/updater/presentation/updater_notifier.dart';
import 'package:alloy/features/updater/presentation/updater_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Watches the updater and opens the update dialog when a check finds a
/// release by itself.
///
/// Manual checks from the settings screen never set the prompt flag, so the
/// dialog does not cover the screen the listener is already looking at. A tap
/// on the update notification requests the dialog through
/// [updateLaunchRequestProvider]; the plugin is initialized here because this
/// widget lives for the whole session.
class UpdatePrompt extends ConsumerStatefulWidget {
  /// Creates the prompt around the app content.
  const new({required this.child, super.key});

  /// Content that stays visible under the dialog.
  final Widget child;

  @override
  ConsumerState<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends ConsumerState<UpdatePrompt> {
  var _open = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initializeNotifications());
  }

  Future<void> _initializeNotifications() async {
    if (!ref.read(updaterEnabledProvider)) return;
    final presenter = ref.read(updateNotificationPresenterProvider);
    try {
      await presenter.initialize(onTap: _requestDialog);
      if (!mounted) return;
      if (await presenter.launchedFromNotification()) {
        await ref.read(updaterProvider.notifier).openFromNotification();
      }
    } on Exception catch (error, stackTrace) {
      // A notification system that cannot start must not take the app down;
      // the manual update screen keeps working.
      Logger.error(
        'Could not start the update notifications',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
  }

  void _requestDialog() {
    if (!mounted) return;
    ref.read(updateLaunchRequestProvider.notifier).request();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(updateLaunchRequestProvider, (previous, next) {
      if (previous == null || next <= previous) return;
      unawaited(ref.read(updaterProvider.notifier).openFromNotification());
    });
    ref.listen(updaterProvider, (previous, next) {
      if (!next.prompt || next.phase != UpdatePhase.available || _open) {
        return;
      }
      _open = true;
      unawaited(
        showUpdateDialog(context).whenComplete(() {
          if (mounted) _open = false;
        }),
      );
    });
    return widget.child;
  }
}
