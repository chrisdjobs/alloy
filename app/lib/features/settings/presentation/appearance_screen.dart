import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Appearance settings hub: general look, player, mini-player, widget and home.
///
/// The general look and the player are wired; the other pages are designed but
/// not connected to the app yet.
class AppearanceScreen extends ConsumerWidget {
  /// Creates the appearance hub.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);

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
          icon: context.icons.play,
          title: l10n.playerTitle,
          subtitle: _playerBackgroundName(l10n, settings.playerBackground),
          onTap: () => context.push('/settings/appearance/player'),
        ),
        SettingsRow(
          icon: context.icons.queue,
          title: l10n.miniPlayerTitle,
          subtitle: l10n.comingSoon,
          onTap: () => context.push('/settings/appearance/mini-player'),
        ),
        SettingsRow(
          icon: context.icons.widget,
          title: l10n.widgetTitle,
          subtitle: l10n.comingSoon,
          onTap: () => context.push('/settings/appearance/widget'),
        ),
        SettingsRow(
          icon: context.icons.home,
          title: l10n.homeTitle,
          subtitle: l10n.comingSoon,
          onTap: () => context.push('/settings/appearance/home'),
        ),
      ],
    );
  }
}

/// Localized name of the player [background].
String _playerBackgroundName(
  AppLocalizations l10n,
  PlayerBackground background,
) {
  return switch (background) {
    PlayerBackground.blurredCover => l10n.optionBlurredCover,
    PlayerBackground.coverGradient => l10n.playerBackgroundGradient,
    PlayerBackground.black => l10n.playerBackgroundBlack,
  };
}
