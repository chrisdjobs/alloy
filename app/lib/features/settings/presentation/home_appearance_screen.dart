import 'dart:async';

import 'package:alloy/features/settings/presentation/widgets/pending_appearance.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Home appearance: header and section order, designed but not wired yet.
class HomeAppearanceScreen extends StatelessWidget {
  /// Creates the home appearance screen.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SettingsSubScreen(
      title: l10n.homeTitle,
      children: [
        const AppearancePendingHint(),
        SettingsSection(title: l10n.homeHeaderSection),
        PendingChoiceSection(
          labels: [
            l10n.homeHeaderTitle,
            l10n.homeHeaderLogo,
            l10n.homeHeaderIconGlow,
          ],
          selected: const {2},
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xl,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Text(
            l10n.homeSectionsHint,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
        _HomeSectionRow(title: l10n.homeSectionQuickAccess),
        _HomeSectionRow(title: l10n.mixesForYou),
        _HomeSectionRow(title: l10n.homeSectionRecentlyPlayed),
        _HomeSectionRow(title: l10n.mostPlayed),
        _HomeSectionRow(title: l10n.activity),
        _HomeSectionRow(title: l10n.statistics),
      ],
    );
  }
}

/// Home section row: title, switch and drag glyph, as in the reference.
class _HomeSectionRow extends ConsumerWidget {
  const new({required this.title});

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppTextStyles.title)),
          SettingsSwitch(
            value: true,
            onChanged: (_) {
              unawaited(AppToast.of(context, ref).show(l10n.comingSoon));
            },
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            context.icons.dragHandle,
            size: AppSizing.settingsRowIcon,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
