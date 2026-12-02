import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Layout shared by every onboarding screen.
///
/// The step dots and the skip action sit on top, the message centers in the
/// free space and the actions stay pinned to the bottom, as in the visual
/// references.
class OnboardingPage extends StatelessWidget {
  /// Creates the page around one [title], its [body] and its actions.
  const new({
    required this.step,
    required this.icon,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryBusy = false,
    this.secondaryLabel,
    this.onSecondary,
    this.onSkip,
    this.logoAsset,
    this.children = const [],
    super.key,
  });

  /// Screen being shown; decides which step dot is active.
  final OnboardingStep step;

  /// Glyph shown inside the badge over the title.
  final IconData icon;

  /// Launcher icon of the active preset, drawn in place of [icon] when the
  /// screen is the welcome one.
  final String? logoAsset;

  /// Screen title.
  final String title;

  /// Explanation under the title.
  final String body;

  /// Label of the filled action pinned to the bottom.
  final String primaryLabel;

  /// Runs the filled action.
  final VoidCallback onPrimary;

  /// Whether the filled action is running and shows a spinner.
  final bool primaryBusy;

  /// Optional label of the text action under the filled one.
  final String? secondaryLabel;

  /// Runs the optional text action.
  final VoidCallback? onSecondary;

  /// Leaves the onboarding; only the intermediate screens offer it.
  final VoidCallback? onSkip;

  /// Extra content of the screen, such as tips or a color picker.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                children: [
                  _StepDots(step: step),
                  const Spacer(),
                  if (onSkip != null)
                    TextButton(
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                      ),
                      child: Text(l10n.onboardingSkip),
                    ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: logoAsset == null
                              ? _IconBadge(icon: icon)
                              : _LogoBadge(asset: logoAsset!, fallback: icon),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headline,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          body,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (children.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xl),
                          ...children,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              height: AppSizing.onboardingButton,
              child: FilledButton(
                onPressed: primaryBusy ? null : onPrimary,
                style: FilledButton.styleFrom(
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.pill,
                  ),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  disabledBackgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.5,
                  ),
                  disabledForegroundColor: theme.colorScheme.onPrimary,
                  textStyle: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: primaryBusy
                    ? SizedBox.square(
                        dimension: AppSizing.inlineProgress,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : Text(primaryLabel),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (secondaryLabel != null)
              TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: Text(secondaryLabel!),
              )
            else
              const SizedBox(height: AppSpacing.xs),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

/// One dot per step, the active one stretched into a pill.
class _StepDots extends StatelessWidget {
  const new({required this.step});

  final OnboardingStep step;

  @override
  Widget build(BuildContext context) {
    final active = OnboardingStep.values.indexOf(step);
    final primary = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < OnboardingStep.values.length; index++)
          AnimatedContainer(
            duration: AppDurations.onboardingStep,
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.only(right: AppSpacing.xs),
            width: index == active
                ? AppSizing.onboardingDotActive
                : AppSizing.onboardingDot,
            height: AppSizing.onboardingDot,
            decoration: BoxDecoration(
              color: index == active ? primary : AppColors.outline,
              borderRadius: AppRadii.pill,
            ),
          ),
      ],
    );
  }
}

/// Muted circle behind the glyph of the screen.
class _IconBadge extends StatelessWidget {
  const new({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizing.onboardingIcon,
      height: AppSizing.onboardingIcon,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: AppSizing.onboardingIconGlyph,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

/// Launcher icon of the active preset, masked like it is on the home screen.
///
/// Falls back to the screen glyph if the asset cannot be decoded, so a missing
/// preset never leaves an empty square on the welcome screen.
class _LogoBadge extends StatelessWidget {
  const new({required this.asset, required this.fallback});

  final String asset;
  final IconData fallback;

  @override
  Widget build(BuildContext context) {
    final pixels =
        AppSizing.onboardingLogo * MediaQuery.devicePixelRatioOf(context);

    return SizedBox.square(
      dimension: AppSizing.onboardingLogo,
      child: ClipRRect(
        borderRadius: AppRadii.cardLarge,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          cacheWidth: pixels.round(),
          errorBuilder: (context, error, stackTrace) =>
              _IconBadge(icon: fallback),
        ),
      ),
    );
  }
}
