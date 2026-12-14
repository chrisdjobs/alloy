import 'package:alloy/features/settings/presentation/widgets/pending_appearance.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Mini-player appearance, designed from the reference but not wired yet.
class MiniPlayerAppearanceScreen extends StatelessWidget {
  /// Creates the mini-player appearance screen.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SettingsSubScreen(
      title: l10n.miniPlayerTitle,
      children: [
        const AppearancePendingHint(),
        SettingsSection(title: l10n.miniPlayerSecondLine),
        PendingChoiceSection(
          labels: [l10n.sortAlbum, l10n.sortArtist],
          selected: const {1},
        ),
        SettingsSection(title: l10n.shapeSection),
        PendingChoiceSection(
          labels: [
            l10n.miniPlayerShapeFloatingCard,
            l10n.optionBar,
            l10n.optionPill,
          ],
          selected: const {0},
        ),
        SettingsSection(title: l10n.miniPlayerProgress),
        PendingChoiceSection(
          labels: [
            l10n.miniPlayerProgressLine,
            l10n.miniPlayerProgressRing,
            l10n.optionNone,
          ],
          selected: const {0},
        ),
        SettingsSection(title: l10n.backgroundSection),
        PendingChoiceSection(
          labels: [
            l10n.optionCoverColor,
            l10n.optionBlurredCover,
            l10n.optionSolid,
          ],
          selected: const {1},
        ),
        SettingsSection(title: l10n.miniPlayerButtons),
        PendingChoiceSection(
          description: l10n.miniPlayerButtonsDescription,
          labels: [l10n.playPause, l10n.next, l10n.previous],
          selected: const {0, 1},
        ),
        SettingsSection(title: l10n.coverSection),
        PendingChoiceSection(
          labels: [
            l10n.optionRounded,
            l10n.optionCircle,
            l10n.miniPlayerCoverSpinning,
          ],
          selected: const {0},
        ),
        SettingsSection(title: l10n.miniPlayerQuickActions),
        PendingChoiceSection(
          description: l10n.miniPlayerQuickActionsDescription,
          labels: [
            l10n.shareSong,
            l10n.sleepTimer,
            l10n.addToQueue,
            l10n.favorites,
            l10n.addToPlaylist,
          ],
          selected: const {0},
        ),
      ],
    );
  }
}
