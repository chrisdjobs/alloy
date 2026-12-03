import 'dart:async';

import 'package:alloy/core/platform/notification_permission.dart';
import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/notification_permission_provider.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the notification permission that powers the media controls.
///
/// A denial never blocks the onboarding: playback works without the media
/// notification, so the screen only explains what is missing.
class NotificationsScreen extends ConsumerStatefulWidget {
  /// Creates the notifications screen.
  const new({
    required this.onNext,
    required this.onSkip,
    required this.onNotificationGranted,
    super.key,
  });

  /// Moves to the music screen.
  final VoidCallback onNext;

  /// Leaves the onboarding and opens Home.
  final VoidCallback onSkip;

  /// Starts the media session that needs the permission just granted.
  final Future<void> Function() onNotificationGranted;

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  var _requesting = false;
  NotificationPermissionStatus? _status;

  bool get _denied => switch (_status) {
    NotificationPermissionStatus.denied ||
    NotificationPermissionStatus.permanentlyDenied => true,
    _ => false,
  };

  Future<void> _allow() async {
    setState(() => _requesting = true);
    final status = await ref.read(notificationPermissionProvider).request();
    if (!mounted) return;
    if (status == NotificationPermissionStatus.granted) {
      // The foreground service can only post its notification once the
      // permission is granted, so the media session starts here.
      await widget.onNotificationGranted();
      if (!mounted) return;
    }
    setState(() {
      _requesting = false;
      _status = status;
    });
    if (status == NotificationPermissionStatus.granted) widget.onNext();
  }

  Future<void> _continueAfterDenial() async {
    setState(() => _requesting = true);
    final status = await ref.read(notificationPermissionProvider).status();
    if (!mounted) return;
    if (status == NotificationPermissionStatus.granted) {
      // The user may have granted it from the system settings the screen
      // opened; the media session still needs starting before leaving.
      await widget.onNotificationGranted();
      if (!mounted) return;
      widget.onNext();
      return;
    }
    setState(() => _requesting = false);
    widget.onNext();
  }

  void _openSettings() {
    unawaited(ref.read(notificationPermissionProvider).openSettings());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final permanentlyDenied =
        _status == NotificationPermissionStatus.permanentlyDenied;

    return OnboardingPage(
      step: OnboardingStep.notifications,
      icon: context.icons.audio,
      title: l10n.onboardingNotificationsTitle,
      body: l10n.onboardingNotificationsBody,
      onSkip: widget.onSkip,
      primaryLabel: _denied
          ? l10n.onboardingContinue
          : l10n.onboardingNotificationsAllow,
      onPrimary: _denied ? _continueAfterDenial : _allow,
      primaryBusy: _requesting,
      secondaryLabel: _denied
          ? (permanentlyDenied
                ? l10n.onboardingNotificationsOpenSettings
                : null)
          : l10n.onboardingNotificationsNotNow,
      onSecondary: _denied
          ? (permanentlyDenied ? _openSettings : null)
          : widget.onNext,
      children: [
        if (_denied)
          Text(
            l10n.onboardingNotificationsDenied,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}
