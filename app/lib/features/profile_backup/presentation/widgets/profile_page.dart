import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Page of the profile backup screens: back arrow, title and scrolling body.
///
/// It mirrors the settings sub-screens so the feature feels like another
/// settings page, without importing another feature's presentation layer.
class ProfileBackupPage extends StatelessWidget {
  /// Creates the page with [children] under the header.
  const new({required this.title, required this.children, super.key});

  /// Title shown next to the back arrow.
  final String title;

  /// Content under the header.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AlloyPageHeader(
            title: title,
            leading: IconButton(
              onPressed: () => context.pop(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// Uppercase section title of a profile screen.
class ProfileSection extends StatelessWidget {
  /// Creates the section title.
  const new({required this.title, super.key});

  /// Title, rendered in uppercase.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: Text(
        title.toUpperCase(),
        style: AppTextStyles.sectionHeader.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

/// Surface card that introduces a profile screen.
class ProfileIntroCard extends StatelessWidget {
  /// Creates the card with [icon] and [body].
  const new({required this.icon, required this.body, super.key});

  /// Glyph of the card.
  final IconData icon;

  /// Copy that explains the screen.
  final String body;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        0,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: AppSizing.settingsRowIcon, color: accent),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  body,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-width primary action of a profile screen.
class ProfileActionButton extends StatelessWidget {
  /// Creates the button.
  const new({
    required this.label,
    required this.busyLabel,
    required this.busy,
    required this.icon,
    required this.onPressed,
    super.key,
  });

  /// Label when the action can run.
  final String label;

  /// Label while the action runs.
  final String busyLabel;

  /// Whether the action is running.
  final bool busy;

  /// Glyph before the label.
  final IconData icon;

  /// Runs the action; null when it must not start.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            shape: const RoundedRectangleBorder(borderRadius: AppRadii.pill),
            backgroundColor: accent,
            foregroundColor: AppColors.onAccent,
            disabledBackgroundColor: accent.withValues(alpha: 0.5),
            disabledForegroundColor: AppColors.onAccent,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            textStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          icon: busy
              ? const SizedBox.square(
                  dimension: AppSizing.inlineProgress,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onAccent,
                  ),
                )
              : Icon(icon, size: 20),
          label: Text(busy ? busyLabel : label),
        ),
      ),
    );
  }
}

/// Row that explains one category carried by the profile, or opens one.
///
/// With [onTap] it behaves like a settings row; without it, it only lists
/// what the file contains.
class ProfileRow extends StatelessWidget {
  /// Creates the row.
  const new({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    super.key,
  });

  /// Glyph on the left.
  final IconData icon;

  /// Row title.
  final String title;

  /// Secondary line under the title.
  final String subtitle;

  /// Opens another screen; null for a plain description row.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final onTap = this.onTap;
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: AppSizing.settingsRowIcon,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: AppTextStyles.trackTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTextStyles.trackArtist.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.md),
            Icon(
              context.icons.forward,
              size: 22,
              color: AppColors.textSecondary,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}
