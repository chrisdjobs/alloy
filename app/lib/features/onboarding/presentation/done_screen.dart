import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Closing onboarding screen; leaves for Home.
class DoneScreen extends StatelessWidget {
  /// Creates the closing screen.
  const new({required this.onFinish, super.key});

  /// Marks the onboarding as done and opens Home.
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return OnboardingPage(
      step: OnboardingStep.done,
      icon: context.icons.check,
      title: l10n.onboardingDoneTitle,
      body: l10n.onboardingDoneBody,
      primaryLabel: l10n.onboardingDoneAction,
      onPrimary: onFinish,
    );
  }
}
