import 'dart:async';

import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Note at the top of an appearance page whose controls are not wired yet.
class AppearancePendingHint extends StatelessWidget {
  /// Creates the note; a null [text] shows the generic appearance note.
  const new({this.text, super.key});

  /// Message to show; null shows the generic appearance pending note.
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      child: Text(
        text ?? AppLocalizations.of(context).appearancePendingHint,
        style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

/// Row of choice chips on a page that is designed but not wired.
///
/// Tapping a chip shows the "coming soon" message instead of storing a value.
class PendingChoiceSection extends ConsumerWidget {
  /// Creates the section with the localized [labels] already picked.
  const new({
    required this.labels,
    required this.selected,
    this.title,
    this.description,
    super.key,
  });

  /// Uppercase header above the chips, if any.
  final String? title;

  /// Caption between the header and the chips, if any.
  final String? description;

  /// Chip labels, in display order.
  final List<String> labels;

  /// Indexes of the chips drawn as picked.
  final Set<int> selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    void showComingSoon() {
      unawaited(AppToast.of(context, ref).show(l10n.comingSoon));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title case final title?) SettingsSection(title: title),
        if (description case final description?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              0,
            ),
            child: Text(
              description,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            0,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var index = 0; index < labels.length; index++)
                AppChoiceChip(
                  label: labels[index],
                  selected: selected.contains(index),
                  onTap: showComingSoon,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Static switch on a page that is designed but not wired.
class PendingToggleRow extends ConsumerWidget {
  /// Creates the row with a fixed [value].
  const new({
    required this.title,
    required this.subtitle,
    this.value = true,
    super.key,
  });

  /// Row title.
  final String title;

  /// Explanation under the title.
  final String subtitle;

  /// Whether the switch is drawn on.
  final bool value;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return SettingsToggleRow(
      title: title,
      subtitle: subtitle,
      value: value,
      onChanged: (_) {
        unawaited(AppToast.of(context, ref).show(l10n.comingSoon));
      },
    );
  }
}

/// Static slider on a page that is designed but not wired.
class PendingSliderRow extends StatelessWidget {
  /// Creates the slider with a fixed [value] between 0 and [max].
  const new({
    required this.title,
    required this.label,
    required this.value,
    this.max = 1,
    super.key,
  });

  /// Slider label.
  final String title;

  /// Value drawn on the right, already formatted.
  final String label;

  /// Value that fills the track, between 0 and [max].
  final double value;

  /// Value that fills the whole track.
  final double max;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTextStyles.title)),
              Text(
                label,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: LinearProgressIndicator(
              value: max == 0 ? 0 : (value / max).clamp(0, 1),
              minHeight: 3,
              backgroundColor: AppColors.outline,
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
        ],
      ),
    );
  }
}
