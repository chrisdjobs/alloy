import 'dart:async';

import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Android home-screen widget appearance: shape, background, play button,
/// cover, previous and next, and time.
class WidgetAppearanceScreen extends ConsumerWidget {
  /// Creates the widget appearance screen.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return SettingsSubScreen(
      title: l10n.widgetTitle,
      children: [
        SettingsSection(title: l10n.shapeSection),
        _ChoiceWrap(
          children: [
            for (final shape in WidgetShape.values)
              AppChoiceChip(
                label: _shapeName(l10n, shape),
                selected: settings.widgetShape == shape,
                onTap: () => unawaited(notifier.setWidgetShape(shape)),
              ),
          ],
        ),
        SettingsSection(title: l10n.backgroundSection),
        _ChoiceWrap(
          children: [
            for (final background in WidgetBackground.values)
              AppChoiceChip(
                label: _backgroundName(l10n, background),
                selected: settings.widgetBackground == background,
                onTap: () =>
                    unawaited(notifier.setWidgetBackground(background)),
              ),
          ],
        ),
        SettingsSection(title: l10n.playButtonSection),
        _ChoiceWrap(
          children: [
            for (final button in WidgetPlayButton.values)
              AppChoiceChip(
                label: _playButtonName(l10n, button),
                selected: settings.widgetPlayButton == button,
                onTap: () => unawaited(notifier.setWidgetPlayButton(button)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SettingsToggleRow(
          title: l10n.coverSection,
          subtitle: l10n.widgetCoverDescription,
          value: settings.widgetCoverEnabled,
          onChanged: (enabled) =>
              unawaited(notifier.setWidgetCoverEnabled(enabled)),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsToggleRow(
          title: l10n.previousNext,
          subtitle: l10n.widgetPreviousNextDescription,
          value: settings.widgetPreviousNextEnabled,
          onChanged: (enabled) =>
              unawaited(notifier.setWidgetPreviousNextEnabled(enabled)),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsToggleRow(
          title: l10n.widgetTime,
          subtitle: l10n.widgetTimeDescription,
          value: settings.widgetTimeEnabled,
          onChanged: (enabled) =>
              unawaited(notifier.setWidgetTimeEnabled(enabled)),
        ),
      ],
    );
  }
}

/// Choice chips of one section, wrapped on narrow screens.
class _ChoiceWrap extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: children,
      ),
    );
  }
}

/// Localized name of a widget [shape].
String _shapeName(AppLocalizations l10n, WidgetShape shape) {
  return switch (shape) {
    WidgetShape.bar => l10n.optionBar,
    WidgetShape.square => l10n.widgetShapeSquare,
    WidgetShape.coverEdge => l10n.widgetShapeCoverEdge,
  };
}

/// Localized name of a widget [background].
String _backgroundName(AppLocalizations l10n, WidgetBackground background) {
  return switch (background) {
    WidgetBackground.coverColor => l10n.optionCoverColor,
    WidgetBackground.blurredCover => l10n.optionBlurredCover,
    WidgetBackground.dark => l10n.optionDark,
    WidgetBackground.translucent => l10n.widgetBackgroundTranslucent,
  };
}

/// Localized name of a widget [button].
String _playButtonName(AppLocalizations l10n, WidgetPlayButton button) {
  return switch (button) {
    WidgetPlayButton.white => l10n.widgetPlayWhite,
    WidgetPlayButton.accent => l10n.widgetPlayAccent,
  };
}
