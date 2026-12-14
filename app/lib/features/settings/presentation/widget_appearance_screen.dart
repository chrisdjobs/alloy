import 'package:alloy/features/settings/presentation/widgets/pending_appearance.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Android home-screen widget appearance, designed but not built yet.
class WidgetAppearanceScreen extends StatelessWidget {
  /// Creates the widget appearance screen.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SettingsSubScreen(
      title: l10n.widgetTitle,
      children: [
        AppearancePendingHint(text: l10n.widgetPendingHint),
        SettingsSection(title: l10n.shapeSection),
        PendingChoiceSection(
          labels: [
            l10n.optionBar,
            l10n.widgetShapeSquare,
            l10n.widgetShapeCoverEdge,
          ],
          selected: const {1},
        ),
        SettingsSection(title: l10n.backgroundSection),
        PendingChoiceSection(
          labels: [
            l10n.optionCoverColor,
            l10n.optionBlurredCover,
            l10n.optionDark,
            l10n.widgetBackgroundTranslucent,
          ],
          selected: const {0},
        ),
        SettingsSection(title: l10n.playButtonSection),
        PendingChoiceSection(
          labels: [l10n.widgetPlayWhite, l10n.widgetPlayAccent],
          selected: const {1},
        ),
        PendingToggleRow(
          title: l10n.coverSection,
          subtitle: l10n.widgetCoverDescription,
        ),
        PendingToggleRow(
          title: l10n.previousNext,
          subtitle: l10n.widgetPreviousNextDescription,
        ),
        PendingToggleRow(
          title: l10n.widgetTime,
          subtitle: l10n.widgetTimeDescription,
          value: false,
        ),
      ],
    );
  }
}
