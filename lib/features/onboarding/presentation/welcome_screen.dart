import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// First onboarding screen: what the app is and what it never does.
class WelcomeScreen extends StatelessWidget {
  /// Creates the welcome screen.
  const new({required this.onNext, super.key});

  /// Moves to the tips screen.
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return OnboardingPage(
      step: OnboardingStep.welcome,
      icon: context.icons.library,
      title: l10n.onboardingWelcomeTitle,
      body: l10n.onboardingWelcomeBody,
      primaryLabel: l10n.onboardingWelcomeAction,
      onPrimary: onNext,
    );
  }
}
