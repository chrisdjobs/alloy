import 'package:alloy/features/settings/presentation/widgets/pending_appearance.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Player appearance, designed from the reference but not wired yet.
class PlayerAppearanceScreen extends StatelessWidget {
  /// Creates the player appearance screen.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SettingsSubScreen(
      title: l10n.playerTitle,
      children: [
        const AppearancePendingHint(),
        SettingsSection(title: l10n.playerBackgroundSection),
        PendingToggleRow(
          title: l10n.playerTintWithCover,
          subtitle: l10n.playerTintWithCoverSubtitle,
        ),
        PendingChoiceSection(
          labels: [
            l10n.optionBlurredCover,
            l10n.playerBackgroundGradient,
            l10n.playerBackgroundBlack,
          ],
          selected: const {0},
        ),
        PendingChoiceSection(
          title: l10n.playerMotion,
          labels: [
            l10n.playerMotionStill,
            l10n.playerMotionSlow,
            l10n.playerMotionNormal,
            l10n.playerMotionFast,
          ],
          selected: const {1},
        ),
        PendingSliderRow(
          title: l10n.playerBlur,
          label: '32',
          value: 32,
          max: 50,
        ),
        PendingSliderRow(title: l10n.playerDarken, label: '40%', value: 0.4),
        SettingsSection(title: l10n.playerControlsSection),
        PendingChoiceSection(
          title: l10n.playerProgressBar,
          labels: [
            l10n.playerProgressMaterial,
            l10n.playerProgressThin,
            l10n.playerProgressWave,
            l10n.playerProgressSongWaveform,
          ],
          selected: const {3},
        ),
        PendingChoiceSection(
          title: l10n.playerHandle,
          labels: [l10n.optionNone, l10n.optionCircle, l10n.optionPill],
          selected: const {0},
        ),
        PendingChoiceSection(
          title: l10n.playButtonSection,
          labels: [
            l10n.optionCircle,
            l10n.optionRounded,
            l10n.playerPlayOutline,
            l10n.playerPlayIconOnly,
          ],
          selected: const {0},
        ),
        PendingChoiceSection(
          title: l10n.playerSize,
          labels: [l10n.optionSmall, l10n.optionMedium, l10n.optionLarge],
          selected: const {1},
        ),
        PendingChoiceSection(
          title: l10n.previousNext,
          labels: [l10n.optionSmall, l10n.optionMedium, l10n.optionLarge],
          selected: const {0},
        ),
        PendingChoiceSection(
          title: l10n.playerHold,
          description: l10n.playerHoldDescription,
          labels: const ['5 s', '10 s', '15 s', '30 s'],
          selected: const {0},
        ),
        SettingsSection(title: l10n.playerInfoSection),
        PendingChoiceSection(
          title: l10n.playerTechnicalLine,
          description: l10n.playerTechnicalLineDescription,
          labels: [
            l10n.playerTechnicalKhz,
            l10n.playerTechnicalKbps,
            l10n.playerTechnicalFormat,
            l10n.playerTechnicalPosition,
          ],
          selected: const {0, 1, 2, 3},
        ),
        PendingChoiceSection(
          title: l10n.playerVolumeBar,
          description: l10n.playerVolumeBarDescription,
          labels: [
            l10n.optionOff,
            l10n.playerVolumeBelow,
            l10n.playerVolumeBesideCover,
            l10n.playerVolumeButton,
          ],
          selected: const {0},
        ),
        PendingChoiceSection(
          title: l10n.playerMeterOverCover,
          description: l10n.playerMeterDescription,
          labels: [
            l10n.optionNone,
            l10n.playerMeterSpectrum,
            l10n.playerMeterPeaks,
            l10n.playerMeterLoudness,
          ],
          selected: const {0},
        ),
        SettingsSection(title: l10n.lyrics),
        PendingChoiceSection(
          title: l10n.playerLyricsButtonOpens,
          labels: [l10n.playerLyricsInPlayer, l10n.playerLyricsFullScreen],
          selected: const {0},
        ),
        PendingChoiceSection(
          title: l10n.playerLyricsTextSize,
          labels: [l10n.optionSmall, l10n.optionMedium, l10n.optionLarge],
          selected: const {1},
        ),
      ],
    );
  }
}
