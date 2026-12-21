import 'dart:async';

import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Reorderable list of the bottom bar tabs.
///
/// The dragged order is shown at once and stored in the settings, so the bar
/// follows the finger instead of snapping back while the write lands.
class NavOrderList extends ConsumerStatefulWidget {
  /// Creates the reorderable tab list.
  const new({super.key});

  @override
  ConsumerState<NavOrderList> createState() => _NavOrderListState();
}

class _NavOrderListState extends ConsumerState<NavOrderList> {
  /// Order shown while the new one is being stored; null follows the settings.
  List<AppTab>? _preview;

  @override
  void initState() {
    super.initState();
    ref.listenManual(settingsProvider.select((settings) => settings.navOrder), (
      _,
      next,
    ) {
      final enabled = [
        for (final tab in next)
          if (isAppTabEnabled(tab)) tab,
      ];
      if (_preview != null && listEquals(_preview, enabled)) {
        setState(() => _preview = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(
      settingsProvider.select((settings) => settings.navOrder),
    );
    final order = [
      for (final tab in _preview ?? stored)
        if (isAppTabEnabled(tab)) tab,
    ];

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: order.length,
      proxyDecorator: _rowProxy,
      onReorderItem: (oldIndex, newIndex) {
        final next = List<AppTab>.of(order);
        next.insert(newIndex, next.removeAt(oldIndex));
        setState(() => _preview = next);
        unawaited(ref.read(settingsProvider.notifier).setNavOrder(next));
      },
      itemBuilder: (context, index) {
        final tab = order[index];
        return _NavOrderRow(key: ValueKey(tab), index: index, tab: tab);
      },
    );
  }
}

/// Keeps the dragged row looking like itself instead of an elevated card.
Widget _rowProxy(Widget child, int index, Animation<double> animation) {
  return Material(type: MaterialType.transparency, child: child);
}

/// Row of the bottom bar order: icon, name and drag handle.
class _NavOrderRow extends StatelessWidget {
  const new({required this.index, required this.tab, super.key});

  final int index;
  final AppTab tab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(
            _tabIcon(context.icons, tab),
            size: AppSizing.settingsRowIcon,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Text(_tabName(l10n, tab), style: AppTextStyles.title),
          ),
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

/// Chips that pick the destination the app opens on next launch.
class StartTabChoices extends ConsumerWidget {
  /// Creates the startup destination choices.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final startTab = ref.watch(
      settingsProvider.select((settings) => settings.startTab),
    );
    final notifier = ref.read(settingsProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final tab in enabledAppTabs)
            AppChoiceChip(
              label: _tabName(l10n, tab),
              selected: startTab == tab,
              onTap: () => unawaited(notifier.setStartTab(tab)),
            ),
        ],
      ),
    );
  }
}

/// Chips that pick the library section shown when Alloy opens on Library.
class LibraryStartTabChoices extends ConsumerWidget {
  /// Creates the library start tab choices.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final libraryTab = ref.watch(
      settingsProvider.select((settings) => settings.libraryStartTab),
    );
    final notifier = ref.read(settingsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(
            l10n.libraryStartTab,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final tab in LibraryStartTab.values)
                AppChoiceChip(
                  label: _libraryTabName(l10n, tab),
                  selected: libraryTab == tab,
                  onTap: () => unawaited(notifier.setLibraryStartTab(tab)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Localized name of [tab] in the library start tab choices.
String _libraryTabName(AppLocalizations l10n, LibraryStartTab tab) {
  return switch (tab) {
    LibraryStartTab.tracks => l10n.libraryTracks,
    LibraryStartTab.playlists => l10n.libraryPlaylists,
    LibraryStartTab.artists => l10n.libraryArtists,
    LibraryStartTab.albums => l10n.libraryAlbums,
  };
}

/// Localized name of [tab] in the bottom bar.
String _tabName(AppLocalizations l10n, AppTab tab) {
  return switch (tab) {
    AppTab.home => l10n.homeTitle,
    AppTab.discover => l10n.discoverTitle,
    AppTab.library => l10n.libraryTitle,
    AppTab.downloader => l10n.downloaderTitle,
    AppTab.me => l10n.meTitle,
  };
}

/// Glyph of [tab] in the active icon pack.
IconData _tabIcon(AppIconSet icons, AppTab tab) {
  return switch (tab) {
    AppTab.home => icons.home,
    AppTab.discover => icons.discover,
    AppTab.library => icons.library,
    AppTab.downloader => icons.downloader,
    AppTab.me => icons.me,
  };
}
