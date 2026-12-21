import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/accent_palette.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:material_ui/material_ui.dart';

/// Optional accent color selection, like the one in the appearance settings.
class AccentScreen extends StatelessWidget {
  /// Creates the accent screen.
  const new({
    required this.settings,
    required this.onAccent,
    required this.onAccentSource,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  /// Current settings; the selected accent comes from them.
  final AppSettings settings;

  /// Picks a custom accent as ARGB.
  final ValueChanged<int> onAccent;

  /// Picks where the accent color comes from; the sources exclude each other.
  final ValueChanged<AccentSource> onAccentSource;

  /// Moves to the notifications screen.
  final VoidCallback onNext;

  /// Leaves the onboarding and opens Home.
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = settings.accentArgb ?? AppAccents.fallback;

    return OnboardingPage(
      step: OnboardingStep.appearance,
      icon: context.icons.appearance,
      title: l10n.onboardingAccentTitle,
      body: l10n.onboardingAccentBody,
      onSkip: onSkip,
      primaryLabel: l10n.onboardingContinue,
      onPrimary: onNext,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            AppChoiceChip(
              label: l10n.accentFromIcon,
              selected: settings.accentSource == AccentSource.icon,
              onTap: () => onAccentSource(AccentSource.icon),
            ),
            AppChoiceChip(
              label: l10n.systemColors,
              selected: settings.accentSource == AccentSource.system,
              onTap: () => onAccentSource(AccentSource.system),
            ),
            AppChoiceChip(
              label: l10n.accentSourceCover,
              selected: settings.accentSource == AccentSource.cover,
              onTap: () => onAccentSource(AccentSource.cover),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final argb in AppAccents.palette)
              _AccentSwatch(
                argb: argb,
                selected:
                    settings.accentSource == AccentSource.manual &&
                    argb == accent,
                onTap: () => onAccent(argb),
              ),
          ],
        ),
      ],
    );
  }
}

/// Round accent color; the selected one carries a ring.
class _AccentSwatch extends StatelessWidget {
  const new({required this.argb, required this.selected, required this.onTap});

  final int argb;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        radius: AppSizing.accentSwatchBox / 2,
        child: SizedBox.square(
          dimension: AppSizing.accentSwatchBox,
          child: Center(
            child: Container(
              width: AppSizing.accentSwatchBox,
              height: AppSizing.accentSwatchBox,
              padding: const EdgeInsets.all(AppSizing.accentSwatchRing),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.textPrimary : Colors.transparent,
                  width: AppSizing.accentSwatchRing,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(argb),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
