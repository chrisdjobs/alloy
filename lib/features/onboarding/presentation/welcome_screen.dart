import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// First onboarding screen: the launcher icon, what the app is and what it
/// never does.
class WelcomeScreen extends ConsumerWidget {
  /// Creates the welcome screen.
  const new({required this.onNext, super.key});

  /// Moves to the tips screen.
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // The icon of the preset the app was built with, the same artwork the
    // launcher shows, so the first screen already looks like the app.
    final preset = ref.watch(activeGradientPresetProvider);

    return OnboardingPage(
      step: OnboardingStep.welcome,
      icon: context.icons.library,
      logoAsset: preset.iconAsset,
      title: l10n.onboardingWelcomeTitle,
      body: l10n.onboardingWelcomeBody,
      primaryLabel: l10n.onboardingWelcomeAction,
      onPrimary: onNext,
    );
  }
}
