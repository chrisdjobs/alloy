import 'dart:async';

import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Appearance settings hub: general look, player, mini-player, widget and home.
///
/// Only the general look is wired; the other groups are designed but not
/// connected yet, so they answer with a "coming soon" message.
class AppearanceScreen extends ConsumerWidget {
  /// Creates the appearance hub.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);

    void showComingSoon() {
      unawaited(AppToast.of(context, ref).show(l10n.comingSoon));
    }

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
          subtitle: l10n.comingSoon,
          onTap: showComingSoon,
        ),
        SettingsRow(
          icon: context.icons.queue,
          title: l10n.miniPlayerTitle,
          subtitle: l10n.comingSoon,
          onTap: showComingSoon,
        ),
        SettingsRow(
          icon: context.icons.widget,
          title: l10n.widgetTitle,
          subtitle: l10n.comingSoon,
          onTap: showComingSoon,
        ),
        SettingsRow(
          icon: context.icons.home,
          title: l10n.homeTitle,
          subtitle: l10n.comingSoon,
          onTap: showComingSoon,
        ),
      ],
    );
  }
}
