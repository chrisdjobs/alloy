import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Appearance settings hub: general look, home and widget.
///
/// Every page stores its options in the settings.
class AppearanceScreen extends ConsumerWidget {
  /// Creates the appearance hub.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final visibleHomeSections = settings.homeSections
        .where((section) => !settings.hiddenHomeSections.contains(section))
        .length;

    return SettingsSubScreen(
      title: l10n.appearanceTitle,
      children: [
        SettingsRow(
          icon: context.icons.appearance,
          title: l10n.generalTitle,
          subtitle: l10n.appearanceSummary(
            iconPackName(l10n, settings.iconPack),
          ),
          onTap: () => context.push('/settings/appearance/general'),
        ),
        SettingsRow(
          icon: context.icons.home,
          title: l10n.homeTitle,
          subtitle: l10n.homeSectionsSummary(
            visibleHomeSections,
            settings.homeSections.length,
          ),
          onTap: () => context.push('/settings/appearance/home'),
        ),
        SettingsRow(
          icon: context.icons.widget,
          title: l10n.widgetTitle,
          subtitle: l10n.widgetAppearanceSummary(
            widgetShapeName(l10n, settings.widgetShape),
            widgetBackgroundName(l10n, settings.widgetBackground),
          ),
          onTap: () => context.push('/settings/appearance/widget'),
        ),
      ],
    );
  }
}
