import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Header shared by the top-level destinations and the settings sub-screens.
///
/// A large left-aligned title, an optional [leading] widget (usually a back
/// button) and trailing [actions], as in the visual references.
class AlloyPageHeader extends StatelessWidget {
  /// Creates the header.
  const new({
    required this.title,
    this.actions = const [],
    this.leading,
    this.center,
    super.key,
  });

  /// Page title, rendered with the headline style.
  final String title;

  /// Trailing icon buttons.
  final List<Widget> actions;

  /// Optional widget before the title.
  final Widget? leading;

  /// Optional widget that replaces the title, such as a search field.
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    final leading = this.leading;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.lg),
      child: Row(
        children: [
          if (leading != null)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.xs,
                right: AppSpacing.sm,
              ),
              child: leading,
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: leading == null ? AppSpacing.page : 0,
              ),
              child:
                  center ??
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headline,
                  ),
            ),
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Row(mainAxisSize: MainAxisSize.min, children: actions),
            ),
        ],
      ),
    );
  }
}
