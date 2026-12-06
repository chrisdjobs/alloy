import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/accent_palette.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Optional accent color selection, like the one in the appearance settings.
class AccentScreen extends StatelessWidget {
  /// Creates the accent screen.
  const new({
    required this.settings,
    required this.onAccent,
    required this.onAccentFromIcon,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  /// Current settings; the selected accent comes from them.
  final AppSettings settings;

  /// Picks a custom accent as ARGB.
  final ValueChanged<int> onAccent;

  /// Makes the accent follow the launcher icon when enabled.
  final ValueChanged<bool> onAccentFromIcon;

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
        _AccentFromIconRow(
          title: l10n.onboardingAccentFromIcon,
          subtitle: l10n.onboardingAccentFromIconBody,
          value: settings.accentFromIcon,
          onChanged: onAccentFromIcon,
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final argb in AppAccents.palette)
              _AccentSwatch(
                argb: argb,
                selected: !settings.accentFromIcon && argb == accent,
                onTap: () => onAccent(argb),
              ),
          ],
        ),
      ],
    );
  }
}

/// Toggle that makes the accent follow the app icon's dominant color.
class _AccentFromIconRow extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.onAccent,
          activeTrackColor: Theme.of(context).colorScheme.primary,
          inactiveThumbColor: AppColors.textMuted,
          inactiveTrackColor: AppColors.outline,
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
