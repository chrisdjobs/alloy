import 'dart:async';

import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Home appearance: header glow, sections that show and in what order.
class HomeAppearanceScreen extends StatelessWidget {
  /// Creates the home appearance screen.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SettingsSubScreen(
      title: l10n.homeTitle,
      children: [
        SettingsSection(title: l10n.homeHeaderSection),
        const _HomeHeaderGlowChoices(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Text(
            l10n.homeSectionsHint,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const _HomeSectionsList(),
      ],
    );
  }
}

/// Chips that pick whether the Home header glow follows the app icon or the
/// playing track's cover.
class _HomeHeaderGlowChoices extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fromCover = ref.watch(
      settingsProvider.select((settings) => settings.homeGradientFromCover),
    );
    final notifier = ref.read(settingsProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          AppChoiceChip(
            label: l10n.homeHeaderIconGlow,
            selected: !fromCover,
            onTap: () => unawaited(notifier.setHomeGradientFromCover(false)),
          ),
          AppChoiceChip(
            label: l10n.homeHeaderCoverGlow,
            selected: fromCover,
            onTap: () => unawaited(notifier.setHomeGradientFromCover(true)),
          ),
        ],
      ),
    );
  }
}

/// Reorderable list of the Home sections, each with a visibility switch.
///
/// The dragged order is shown at once and stored in the settings, so the list
/// follows the finger instead of snapping back while the write lands.
class _HomeSectionsList extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_HomeSectionsList> createState() => _HomeSectionsListState();
}

class _HomeSectionsListState extends ConsumerState<_HomeSectionsList> {
  /// Order shown while the new one is being stored; null follows the settings.
  List<HomeSection>? _preview;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      settingsProvider.select((settings) => settings.homeSections),
      (_, next) {
        if (_preview != null && listEquals(_preview, next)) {
          setState(() => _preview = null);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final order = _preview ?? settings.homeSections;
    final notifier = ref.read(settingsProvider.notifier);

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: order.length,
      proxyDecorator: _rowProxy,
      onReorderItem: (oldIndex, newIndex) {
        final next = List<HomeSection>.of(order);
        next.insert(newIndex, next.removeAt(oldIndex));
        setState(() => _preview = next);
        unawaited(notifier.setHomeSections(next));
      },
      itemBuilder: (context, index) {
        final section = order[index];
        return _HomeSectionRow(
          key: ValueKey(section),
          index: index,
          section: section,
          enabled: !settings.hiddenHomeSections.contains(section),
          onToggle: (enabled) => unawaited(
            notifier.setHiddenHomeSections(
              _withVisibility(
                settings.hiddenHomeSections,
                section,
                hidden: !enabled,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Keeps the dragged row looking like itself instead of an elevated card.
Widget _rowProxy(Widget child, int index, Animation<double> animation) {
  return Material(type: MaterialType.transparency, child: child);
}

/// [sections] with [section] hidden or shown again.
List<HomeSection> _withVisibility(
  List<HomeSection> sections,
  HomeSection section, {
  required bool hidden,
}) {
  final next = List<HomeSection>.of(sections);
  if (hidden) {
    if (!next.contains(section)) next.add(section);
  } else {
    next.remove(section);
  }
  return next;
}

/// Home section row: title, visibility switch and drag handle.
class _HomeSectionRow extends StatelessWidget {
  const new({
    required this.index,
    required this.section,
    required this.enabled,
    required this.onToggle,
    super.key,
  });

  final int index;
  final HomeSection section;
  final bool enabled;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _sectionName(l10n, section),
              style: AppTextStyles.title,
            ),
          ),
          SettingsSwitch(value: enabled, onChanged: onToggle),
          const SizedBox(width: AppSpacing.sm),
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Icon(
                context.icons.dragHandle,
                size: AppSizing.settingsRowIcon,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Localized name of [section] in the Home appearance list.
String _sectionName(AppLocalizations l10n, HomeSection section) {
  return switch (section) {
    HomeSection.quickAccess => l10n.homeSectionQuickAccess,
    HomeSection.mixesForYou => l10n.mixesForYou,
    HomeSection.recentlyPlayed => l10n.homeSectionRecentlyPlayed,
    HomeSection.mostPlayed => l10n.mostPlayed,
    HomeSection.activity => l10n.activity,
    HomeSection.statistics => l10n.statistics,
  };
}
