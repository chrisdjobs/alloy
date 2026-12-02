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
class NotificationsScreen extends ConsumerStatefulWidget {
  /// Creates the notifications screen.
  const new({required this.onNext, required this.onSkip, super.key});

  /// Moves to the music screen.
  final VoidCallback onNext;

  /// Leaves the onboarding and opens Home.
  final VoidCallback onSkip;

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  var _requesting = false;
  var _denied = false;

  Future<void> _allow() async {
    setState(() => _requesting = true);
    final status = await ref.read(notificationPermissionProvider).request();
    if (!mounted) return;
    setState(() {
      _requesting = false;
      _denied = status == NotificationPermissionStatus.denied;
    });
    if (status == NotificationPermissionStatus.granted) widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return OnboardingPage(
      step: OnboardingStep.notifications,
      icon: context.icons.audio,
      title: l10n.onboardingNotificationsTitle,
      body: l10n.onboardingNotificationsBody,
      onSkip: widget.onSkip,
      primaryLabel: _denied
          ? l10n.onboardingContinue
          : l10n.onboardingNotificationsAllow,
      onPrimary: _denied ? widget.onNext : _allow,
      primaryBusy: _requesting,
      secondaryLabel: _denied ? null : l10n.onboardingNotificationsNotNow,
      onSecondary: _denied ? null : widget.onNext,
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
