import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Installed version of the running build.
class UpdateVersionText extends StatelessWidget {
  /// Creates the line with the already formatted [label].
  const new({required this.label, super.key});

  /// Text to show, built by the screen with l10n.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
    );
  }
}

/// Heading and body of the release notes.
class UpdateNotes extends StatelessWidget {
  /// Creates the notes block.
  const new({required this.title, required this.notes, super.key});

  /// Heading above the notes.
  final String title;

  /// Release notes in Markdown, rendered as plain text.
  final String notes;

  @override
  Widget build(BuildContext context) {
    final text = notes.trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadii.card,
          ),
          child: Text(
            text,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Download progress with the transferred size.
class UpdateProgress extends StatelessWidget {
  /// Creates the progress block.
  const new({
    required this.received,
    required this.total,
    required this.label,
    super.key,
  });

  /// Bytes downloaded so far.
  final int received;

  /// Bytes expected; 0 while unknown.
  final int total;

  /// Progress label, built by the caller with l10n.
  final String label;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final fraction = total > 0 ? (received / total).clamp(0.0, 1.0) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            if (fraction != null)
              Text(
                '${(fraction * 100).round()}%',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadii.pill,
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: AppColors.surface,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${formatBytes(received, locale: locale)} / '
          '${formatBytes(total, locale: locale)}',
          style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

/// Full-width action of the updater surfaces.
class UpdateButton extends StatelessWidget {
  /// Creates the button.
  const new({
    required this.label,
    required this.onPressed,
    this.primary = true,
    super.key,
  });

  /// Button label, already localized.
  final String label;

  /// Runs the action; null disables the button.
  final VoidCallback? onPressed;

  /// Whether it is the accent button or a plain text action.
  final bool primary;

  @override
  Widget build(BuildContext context) {
    if (!primary) {
      return TextButton(onPressed: onPressed, child: Text(label));
    }
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
        textStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

/// Centered glyph and message, the idle and result states of a check.
class UpdateStatusMessage extends StatelessWidget {
  /// Creates the message.
  const new({
    required this.icon,
    required this.message,
    required this.button,
    super.key,
  });

  /// Glyph above the message.
  final IconData icon;

  /// What the updater is doing or found.
  final String message;

  /// Action under the message.
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(icon, size: 40, color: AppColors.textSecondary),
        const SizedBox(height: AppSpacing.md),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.lg),
        button,
      ],
    );
  }
}
