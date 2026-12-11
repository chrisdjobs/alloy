import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Round control that marks items while a list is in selection mode.
///
/// An empty ring marks an item that can be marked; the accent fill with a
/// check marks the selected one.
class SelectionCircle extends StatelessWidget {
  /// Creates the control for an item that is [selected] or not.
  const new({required this.selected, super.key});

  /// Whether the item is marked.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      width: AppSizing.selectionDot,
      height: AppSizing.selectionDot,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? accent : Colors.transparent,
        border: Border.all(
          color: selected ? accent : AppColors.textPrimary,
          width: AppSizing.selectionDotStroke,
        ),
      ),
      child: selected
          ? Icon(
              context.icons.check,
              size: AppSizing.selectionDotGlyph,
              color: AppColors.onAccent,
            )
          : null,
    );
  }
}
