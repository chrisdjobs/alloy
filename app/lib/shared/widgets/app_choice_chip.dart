import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Outlined chip that picks one option out of a short list.
///
/// The selected chip fills with the accent; an optional [icon] is drawn in the
/// accent on the other chips, as in the visual references.
class AppChoiceChip extends StatelessWidget {
  /// Creates a chip that calls [onTap] when picked.
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.prefix,
    this.labelStyle,
    super.key,
  });

  /// Text of the option.
  final String label;

  /// Whether this option is the active one.
  final bool selected;

  /// Picked the option.
  final VoidCallback onTap;

  /// Optional glyph before the label.
  final IconData? icon;

  /// Optional short caption before the label, such as `AA` for text size.
  final String? prefix;

  /// Text style of the label; defaults to the body style.
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final radius = BorderRadius.circular(AppRadii.sm);

    // Tweening between the two states keeps the fill, the border, the icon and
    // the label in step when the user picks another option.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: selected ? 1 : 0),
      duration: AppDurations.navPill,
      curve: Curves.easeOut,
      builder: (context, picked, _) {
        final fill = Color.lerp(accent.withAlpha(0), accent, picked)!;
        final border = Color.lerp(AppColors.outline, accent, picked)!;
        final glyph = Color.lerp(accent, AppColors.onAccent, picked)!;
        final labelColor = Color.lerp(
          AppColors.textPrimary,
          AppColors.onAccent,
          picked,
        )!;

        return Material(
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: AppSizing.chipIcon, color: glyph),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  if (prefix != null) ...[
                    Text(
                      prefix!,
                      style: (labelStyle ?? AppTextStyles.body).copyWith(
                        color: glyph,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Text(
                    label,
                    style: (labelStyle ?? AppTextStyles.body).copyWith(
                      color: labelColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
