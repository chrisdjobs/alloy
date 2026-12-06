import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_tip.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Gestures and features worth knowing before the first song.
class TipsScreen extends StatelessWidget {
  /// Creates the tips screen.
  const new({required this.onNext, required this.onSkip, super.key});

  /// Moves to the accent color screen.
  final VoidCallback onNext;

  /// Leaves the onboarding and opens Home.
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final icons = context.icons;

    return OnboardingPage(
      step: OnboardingStep.tips,
      icon: icons.discover,
      title: l10n.onboardingTipsTitle,
      body: l10n.onboardingTipsBody,
      onSkip: onSkip,
      primaryLabel: l10n.onboardingContinue,
      onPrimary: onNext,
      children: [
        OnboardingTip(
          icon: icons.queue,
          title: l10n.onboardingTipQueueTitle,
          body: l10n.onboardingTipQueueBody,
        ),
        OnboardingTip(
          icon: icons.discover,
          title: l10n.onboardingTipDiscoverTitle,
          body: l10n.onboardingTipDiscoverBody,
        ),
        OnboardingTip(
          icon: icons.lyrics,
          title: l10n.onboardingTipLyricsTitle,
          body: l10n.onboardingTipLyricsBody,
        ),
        OnboardingTip(
          icon: icons.play,
          title: l10n.onboardingTipMiniPlayerTitle,
          body: l10n.onboardingTipMiniPlayerBody,
        ),
      ],
    );
  }
}
