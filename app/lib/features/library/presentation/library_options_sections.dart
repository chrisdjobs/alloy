import 'package:alloy/features/library/domain/library_tab_size.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_view_options.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Sample glyph of the tab size chips, the same in every locale.
const String _tabSizeSample = 'AA';

/// Heading of one group inside a library options sheet.
class LibraryOptionsHeading extends StatelessWidget {
  /// Creates the heading with an optional [subtitle].
  const new({required this.label, this.subtitle, super.key});

  /// Group label, such as "View" or "Tabs".
  final String label;

  /// Supporting line under the label.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTextStyles.trackArtist.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// One option of a chip group inside a library options sheet.
class LibraryOptionChoice<T> {
  /// Creates an option with its [value], [label] and optional glyphs.
  const new({required this.value, required this.label, this.icon, this.prefix});

  /// Value picked when the chip is tapped.
  final T value;

  /// Text of the chip.
  final String label;

  /// Optional glyph before the label.
  final IconData? icon;

  /// Optional short caption before the label, such as `AA`.
  final String? prefix;
}

/// Heading and chips of one option group, reused by every section.
class LibraryChipSection<T> extends StatelessWidget {
  /// Creates the section.
  const new({
    required this.title,
    required this.choices,
    required this.selected,
    required this.onSelected,
    this.subtitle,
    super.key,
  });

  /// Heading of the group.
  final String title;

  /// Supporting line under the heading.
  final String? subtitle;

  /// Options of the group.
  final List<LibraryOptionChoice<T>> choices;

  /// Active option.
  final T selected;

  /// Picked another option.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        LibraryOptionsHeading(label: title, subtitle: subtitle),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final choice in choices)
              AppChoiceChip(
                label: choice.label,
                icon: choice.icon,
                prefix: choice.prefix,
                selected: choice.value == selected,
                onTap: () => onSelected(choice.value),
              ),
          ],
        ),
      ],
    );
  }
}

/// Toggle row inside a library options sheet.
class LibraryOptionsSwitchRow extends StatelessWidget {
  /// Creates the row for [label] with the current [value].
  const new({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Text of the row.
  final String label;

  /// Whether the toggle is on.
  final bool value;

  /// Changes the toggle; null keeps the row disabled.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.trackTitle.copyWith(
              color: enabled ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        _OptionsSwitch(value: value, onChanged: onChanged),
      ],
    );
  }
}

/// Shared Tabs section: shows, hides and reorders the library tabs.
///
/// Reused by the options sheet of every library tab.
class LibraryTabsSection extends ConsumerWidget {
  /// Creates the section.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final options = ref.watch(libraryViewOptionsProvider);
    final notifier = ref.read(libraryViewOptionsProvider.notifier);
    final order = options.tabOrder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        LibraryOptionsHeading(
          label: l10n.libraryTabs,
          subtitle: l10n.libraryTabsHint,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var index = 0; index < order.length; index++)
          _MovableTabRow(
            label: libraryTabLabel(l10n, libraryTabOf(order[index])),
            visible: !options.hiddenTabs.contains(order[index]),
            onVisibleChanged: (visible) =>
                notifier.setTabHidden(order[index], !visible),
            onMoveUp: index == 0
                ? null
                : () => notifier.moveTab(order[index], -1),
            onMoveDown: index == order.length - 1
                ? null
                : () => notifier.moveTab(order[index], 1),
          ),
        // Sections this build does not ship are shown switched off, so the
        // shape of the Tabs list matches the visual references.
        for (final label in [
          l10n.recentlyAdded,
          l10n.genres,
          l10n.favorites,
          l10n.homeSectionRecentlyPlayed,
        ])
          _DisabledTabRow(label: label),
      ],
    );
  }
}

/// Shared Tab size section: picks the size of the library tab labels.
///
/// Reused by the options sheet of every library tab.
class LibraryTabSizeSection extends ConsumerWidget {
  /// Creates the section.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final options = ref.watch(libraryViewOptionsProvider);
    final notifier = ref.read(libraryViewOptionsProvider.notifier);

    return LibraryChipSection<LibraryTabSize>(
      title: l10n.libraryTabSize,
      choices: [
        LibraryOptionChoice(
          value: LibraryTabSize.large,
          label: l10n.tabSizeLarge,
          prefix: _tabSizeSample,
        ),
        LibraryOptionChoice(
          value: LibraryTabSize.medium,
          label: l10n.tabSizeMedium,
          prefix: _tabSizeSample,
        ),
        LibraryOptionChoice(
          value: LibraryTabSize.small,
          label: l10n.tabSizeSmall,
          prefix: _tabSizeSample,
        ),
      ],
      selected: options.tabSize,
      onSelected: notifier.setTabSize,
    );
  }
}

class _MovableTabRow extends StatelessWidget {
  const new({
    required this.label,
    required this.visible,
    required this.onVisibleChanged,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final String label;
  final bool visible;
  final ValueChanged<bool> onVisibleChanged;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizing.trackRow,
      child: Row(
        children: [
          _OptionsSwitch(value: visible, onChanged: onVisibleChanged),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackTitle.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          _MoveButton(icon: context.icons.chevronUp, onPressed: onMoveUp),
          _MoveButton(icon: context.icons.chevronDown, onPressed: onMoveDown),
        ],
      ),
    );
  }
}

class _DisabledTabRow extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizing.trackRow,
      child: Row(
        children: [
          const _OptionsSwitch(value: false, onChanged: null),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.trackTitle.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveButton extends StatelessWidget {
  const new({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      color: AppColors.textPrimary,
      disabledColor: AppColors.textMuted,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(
        width: AppSpacing.xl + AppSpacing.lg,
        height: AppSizing.trackRow,
      ),
    );
  }
}

class _OptionsSwitch extends StatelessWidget {
  const new({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.onAccent,
      activeTrackColor: Theme.of(context).colorScheme.primary,
      inactiveThumbColor: AppColors.textMuted,
      inactiveTrackColor: AppColors.outline,
    );
  }
}
