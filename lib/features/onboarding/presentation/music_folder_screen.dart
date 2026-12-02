import 'package:alloy/core/failure.dart';
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/widgets/onboarding_page.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Chooses the music folder and shows what the scan found.
///
/// A denied permission never blocks the onboarding: the screen explains what
/// is missing and offers to retry or to continue with an empty library.
class MusicFolderScreen extends StatelessWidget {
  /// Creates the music folder screen.
  const new({
    required this.tracks,
    required this.scanProgress,
    required this.onScanFolder,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  /// Current library and its load state.
  final AsyncValue<List<Track>> tracks;

  /// Progress of the running scan, if any.
  final AsyncValue<ScanProgress> scanProgress;

  /// Opens the folder picker and scans the chosen folder.
  final VoidCallback onScanFolder;

  /// Moves to the closing screen.
  final VoidCallback onNext;

  /// Leaves the onboarding and opens Home.
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = tracks.value ?? const <Track>[];
    final progress = scanProgress.value;
    final scanning = progress != null && !progress.isComplete;
    final failure = tracks.error;

    final String primaryLabel;
    final VoidCallback onPrimary;
    final String? secondaryLabel;
    final VoidCallback? onSecondary;
    final String? notice;

    if (failure != null) {
      primaryLabel = l10n.onboardingRetry;
      onPrimary = onScanFolder;
      secondaryLabel = l10n.onboardingMusicSkipForNow;
      onSecondary = onNext;
      notice = failure is PermissionFailure
          ? l10n.onboardingMusicPermissionDenied
          : l10n.onboardingMusicError;
    } else if (scanning) {
      primaryLabel = l10n.onboardingMusicScanning;
      onPrimary = onScanFolder;
      secondaryLabel = null;
      onSecondary = null;
      notice = null;
    } else if (library.isNotEmpty) {
      primaryLabel = l10n.onboardingContinue;
      onPrimary = onNext;
      secondaryLabel = l10n.onboardingMusicChange;
      onSecondary = onScanFolder;
      notice = l10n.onboardingMusicReady(library.length);
    } else {
      primaryLabel = l10n.onboardingMusicChoose;
      onPrimary = onScanFolder;
      secondaryLabel = l10n.onboardingMusicSkipForNow;
      onSecondary = onNext;
      notice = null;
    }

    return OnboardingPage(
      step: OnboardingStep.music,
      icon: context.icons.folder,
      title: l10n.onboardingMusicTitle,
      body: l10n.onboardingMusicBody,
      onSkip: onSkip,
      primaryLabel: primaryLabel,
      onPrimary: onPrimary,
      primaryBusy: scanning,
      secondaryLabel: secondaryLabel,
      onSecondary: onSecondary,
      children: [
        if (notice != null)
          Text(
            notice,
            textAlign: TextAlign.center,
            style: library.isNotEmpty
                ? AppTextStyles.title.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  )
                : AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}
