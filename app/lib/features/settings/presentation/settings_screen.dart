import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/library/domain/duplicate_tracks.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/settings/presentation/about_screen.dart';
import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/features/updater/domain/update_providers.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

// Identity card imports, parked with the card at the bottom of this file.
// Uncomment them together when the card comes back.
/*
import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/gradients.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/widgets/preset_glow.dart';
*/

/// Settings hub, reached from the "Me" destination.
///
/// The library counts come from the router, so this feature only imports the
/// library's domain.
class SettingsScreen extends ConsumerWidget {
  /// Creates the settings hub.
  const new({required this.tracks, super.key});

  /// Library tracks and their load state.
  final AsyncValue<List<Track>> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final packageInfo = ref.watch(packageInfoProvider).value;
    // Identity card: parked with the card below.
    // final preset = ref.watch(activeGradientPresetProvider);
    final library = tracks.value;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final librarySize = formatBytes(
      library == null ? 0 : tracksSizeBytes(library),
      locale: locale,
    );

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top-level destination, so the header carries no back arrow, like
          // Home and Discover. Library and Discover center the title against
          // their 48px action buttons; without actions the row is only as tall
          // as the text, so this extra space keeps the title at the same
          // height.
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: AlloyPageHeader(title: l10n.settingsTitle),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              children: [
                // Identity card, parked for now: it only repeated the app
                // name and the library counts, so it stays out until it gets
                // a real, useful purpose. Restore it together with its imports
                // at the top.
                /*
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _IdentityCard(
              title: l10n.appTitle,
              initial: l10n.appTitle.substring(0, 1),
              glow: preset.glow,
              stats: library == null
                  ? null
                  : l10n.libraryStats(
                      l10n.trackCount(library.length),
                      l10n.albumCount(_albums(library)),
                    ),
            ),
          ),*/
                const SizedBox(height: AppSpacing.xl),
                SettingsRow(
                  icon: context.icons.save,
                  title: l10n.profileBackupTitle,
                  subtitle: l10n.profileBackupSummary,
                  onTap: () => context.push('/settings/backup/export'),
                ),
                SettingsRow(
                  icon: context.icons.appearance,
                  title: l10n.appearanceTitle,
                  subtitle: l10n.appearanceSummary(
                    iconPackName(l10n, settings.iconPack),
                  ),
                  onTap: () => context.push('/settings/appearance'),
                ),
                SettingsRow(
                  icon: context.icons.folder,
                  title: l10n.musicAndStorageTitle,
                  subtitle: l10n.musicStorageSummary(
                    l10n.trackCount(library?.length ?? 0),
                    l10n.albumCount(_albumCount(library ?? const [])),
                    librarySize,
                  ),
                  onTap: () => context.push('/settings/storage'),
                ),
                SettingsRow(
                  icon: context.icons.audio,
                  title: l10n.audioTitle,
                  subtitle: equalizerPresetName(l10n, settings.equalizerPreset),
                  onTap: () => context.push('/settings/audio'),
                ),
                SettingsRow(
                  icon: context.icons.language,
                  title: l10n.languageTitle,
                  subtitle: languageName(l10n, settings.localeCode),
                  onTap: () => context.push('/settings/language'),
                ),
                if (ref.watch(updaterEnabledProvider))
                  SettingsRow(
                    icon: context.icons.refresh,
                    title: l10n.updatesTitle,
                    subtitle: l10n.updatesSummary,
                    onTap: () => context.push('/settings/updates'),
                  ),
                SettingsRow(
                  icon: context.icons.privacy,
                  title: l10n.privacyTitle,
                  subtitle: l10n.privacySummary,
                  onTap: () => context.push('/settings/privacy'),
                ),
                SettingsRow(
                  icon: context.icons.about,
                  title: l10n.aboutTitle,
                  subtitle: packageInfo == null
                      ? l10n.comingSoon
                      : '${l10n.versionLabel} '
                            '${packageInfo.version}+${packageInfo.buildNumber}',
                  onTap: () => context.push('/settings/about'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

int _albumCount(List<Track> tracks) {
  return tracks.map((track) => track.album).whereType<String>().toSet().length;
}

// Library counts for the identity card; parked with it.
/*
int _albums(List<Track> tracks) {
  return tracks.map((track) => track.album).whereType<String>().toSet().length;
}
*/

// Identity card, parked for now: no real use yet, see the note in the list.
//
// Identity card: gradient monogram, app name and the library counts.
// The preset glow is painted inside the card and clipped to its radius, so
// the card itself carries the wash instead of sitting on a page-level glow.
/*
class _IdentityCard extends StatelessWidget {
  const new({
    required this.title,
    required this.initial,
    required this.glow,
    this.stats,
  });

  final String title;
  final String initial;
  final List<RadialGradient> glow;
  final String? stats;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return ClipRRect(
      borderRadius: AppRadii.cardLarge,
      child: ColoredBox(
        color: AppColors.surface,
        child: Stack(
          children: [
            Positioned.fill(child: PresetGlow(layers: glow, fadeOut: false)),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Container(
                    width: AppSizing.profileAvatar,
                    height: AppSizing.profileAvatar,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradients.accent(accent),
                    ),
                    child: Text(
                      initial,
                      style: AppTextStyles.headline.copyWith(
                        color: AppColors.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: AppTextStyles.playerTitle),
                        if (stats case final stats?) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            stats,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
} */
