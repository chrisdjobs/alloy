import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// One outlined text field of a metadata editor.
class MetadataEditField extends StatelessWidget {
  /// Creates the field around [controller].
  const new({
    required this.controller,
    required this.label,
    required this.enabled,
    required this.onChanged,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    super.key,
  });

  /// Text shown and edited by the field.
  final TextEditingController controller;

  /// Label floating over the field.
  final String label;

  /// Whether the field accepts input.
  final bool enabled;

  /// Called on every edit.
  final ValueChanged<String> onChanged;

  /// Keyboard layout of the field.
  final TextInputType? keyboardType;

  /// Capitalization applied while typing.
  final TextCapitalization textCapitalization;

  /// Called when the keyboard action is pressed.
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: onSubmitted == null
          ? TextInputAction.next
          : TextInputAction.done,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
      ),
    );
  }
}
