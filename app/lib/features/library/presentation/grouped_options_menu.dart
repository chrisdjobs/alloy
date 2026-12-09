import 'dart:math' as math;

import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// One action of a grouped options menu.
final class OptionsMenuEntry<T> {
  /// Creates an entry that pops [action] when tapped.
  const new({
    required this.action,
    required this.icon,
    required this.label,
    this.iconColor,
    this.enabled = true,
  });

  /// Value reported to the caller when the row is tapped.
  final T action;

  /// Glyph drawn before the label.
  final IconData icon;

  /// Text of the row.
  final String label;

  /// Color of [icon]; the muted text color when null.
  final Color? iconColor;

  /// Whether the row can be tapped.
  final bool enabled;
}

/// Three dots that open [groups] as a grouped, scrollable options menu.
///
/// The actions are grouped with dividers and the menu caps its height, so a
/// long list scrolls instead of running past the edge of the screen. While
/// more actions wait below, a chevron fades in over the last visible row.
class GroupedOptionsMenuButton<T> extends StatelessWidget {
  /// Creates the button for [groups].
  const new({required this.groups, required this.onSelected, super.key});

  /// Actions grouped by what they change.
  final List<List<OptionsMenuEntry<T>>> groups;

  /// Called with the chosen action.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);
    final maxHeight = screen.height * AppSizing.trackMenuMaxHeightFactor;
    final width = math.min(
      screen.width - AppSpacing.page * 2,
      AppSizing.trackMenuMaxWidth,
    );
    final contentHeight = _contentHeight(groups);
    final menuHeight = math.min(contentHeight, maxHeight);

    return PopupMenuButton<T>(
      icon: Icon(context.icons.more),
      tooltip: l10n.moreOptions,
      menuPadding: EdgeInsets.zero,
      // Opening and closing are the whole interaction; the default scale and
      // fade adds a beat between the tap and the action.
      popUpAnimationStyle: AnimationStyle.noAnimation,
      onSelected: onSelected,
      itemBuilder: (context) => [
        _GroupedMenuBody<T>(
          groups: groups,
          width: width,
          height: menuHeight,
          showScrollHint: contentHeight > maxHeight,
        ),
      ],
    );
  }

  /// Height the whole menu needs when nothing is cut off.
  double _contentHeight(List<List<OptionsMenuEntry<T>>> groups) {
    final items = groups.fold(0, (sum, group) => sum + group.length);
    final dividers = groups.length - 1;
    return items * kMinInteractiveDimension +
        dividers * AppSizing.trackMenuDividerHeight;
  }
}

/// One grouped, scrollable body of a grouped options menu.
///
/// A single entry keeps the chevron pinned to the bottom edge of the menu,
/// which a standard item list cannot do.
class _GroupedMenuBody<T> extends PopupMenuEntry<T> {
  const new({
    required this.groups,
    required this.width,
    required this.height,
    required this.showScrollHint,
  });

  final List<List<OptionsMenuEntry<T>>> groups;
  final double width;

  @override
  final double height;

  final bool showScrollHint;

  @override
  bool represents(T? value) => false;

  @override
  State<_GroupedMenuBody<T>> createState() => _GroupedMenuBodyState<T>();
}

class _GroupedMenuBodyState<T> extends State<_GroupedMenuBody<T>> {
  final _controller = ScrollController();
  var _atEnd = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncEnd);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Hides the chevron once the last action is on screen.
  void _syncEnd() {
    if (!_controller.hasClients) return;
    final atEnd = _controller.position.extentAfter <= 1;
    if (atEnd != _atEnd) setState(() => _atEnd = atEnd);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        children: [
          ListView(
            controller: _controller,
            padding: EdgeInsets.zero,
            children: [
              for (final (index, group) in widget.groups.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: AppSizing.trackMenuDividerHeight,
                    thickness: 1,
                    color: AppColors.outline,
                  ),
                for (final entry in group)
                  _OptionsMenuRow<T>(
                    entry: entry,
                    onTap: () => Navigator.of(context).pop(entry.action),
                  ),
              ],
            ],
          ),
          if (widget.showScrollHint && !_atEnd)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.surfaceTransparent, AppColors.surface],
                    ),
                  ),
                  child: SizedBox(
                    height: AppSizing.trackMenuHintHeight,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Icon(
                        context.icons.collapse,
                        size: AppSizing.trackMenuIcon,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One row of the menu.
class _OptionsMenuRow<T> extends StatelessWidget {
  const new({required this.entry, required this.onTap});

  final OptionsMenuEntry<T> entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = entry.enabled;
    final iconColor = enabled
        ? (entry.iconColor ?? AppColors.textSecondary)
        : AppColors.textMuted;
    final labelColor = enabled ? AppColors.textPrimary : AppColors.textMuted;

    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: SizedBox(
          height: kMinInteractiveDimension,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                Icon(
                  entry.icon,
                  size: AppSizing.trackMenuIcon,
                  color: iconColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(color: labelColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
