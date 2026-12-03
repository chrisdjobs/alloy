import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Details of the running package, read once per session.
final packageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return PackageInfo.fromPlatform();
});

/// App identity: icon, name, what Alloy is and the version of this build.
class AboutScreen extends ConsumerWidget {
  /// Creates the about screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final preset = ref.watch(activeGradientPresetProvider);
    final packageInfo = ref.watch(packageInfoProvider).value;

    return SettingsSubScreen(
      title: l10n.aboutTitle,
      children: [
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: _LogoBadge(
            asset: preset.iconAsset,
            fallback: context.icons.about,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Center(child: Text(l10n.appTitle, style: AppTextStyles.headline)),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Text(
            l10n.aboutDescription,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
        if (packageInfo case final info?) ...[
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Text(
              '${l10n.versionLabel} ${info.version}+${info.buildNumber}',
              style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ],
    );
  }
}

/// Launcher icon of the active preset, rounded like on the welcome screen.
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
          errorBuilder: (context, error, stackTrace) => Icon(
            fallback,
            size: AppSizing.onboardingIconGlyph,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
