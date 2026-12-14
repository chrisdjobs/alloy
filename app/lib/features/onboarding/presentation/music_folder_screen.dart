import 'dart:async';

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

/// Finds the music of the device and shows what the scan found.
///
/// On platforms with a device index the scan starts on its own as soon as the
/// screen appears, so the listener never has to choose a folder; the folder
/// picker stays as the fallback on desktop. A denied permission never blocks
/// the onboarding: the screen explains what is missing and offers to retry or
/// to continue with an empty library.
class MusicFolderScreen extends StatefulWidget {
  /// Creates the music folder screen.
  const new({
    required this.tracks,
    required this.scanProgress,
    required this.canScanDevice,
    required this.onScanDevice,
    required this.onScanFolder,
    required this.onNext,
    required this.onSkip,
    super.key,
  });

  /// Current library and its load state.
  final AsyncValue<List<Track>> tracks;

  /// Progress of the running scan, if any.
  final AsyncValue<ScanProgress> scanProgress;

  /// Whether the platform indexes the whole device for audio.
  final bool canScanDevice;

  /// Scans every audio file of the device.
  final Future<void> Function() onScanDevice;

  /// Opens the folder picker and scans the chosen folder.
  final VoidCallback onScanFolder;

  /// Moves to the closing screen.
  final VoidCallback onNext;

  /// Leaves the onboarding and opens Home.
  final VoidCallback onSkip;

  @override
  State<MusicFolderScreen> createState() => _MusicFolderScreenState();
}

class _MusicFolderScreenState extends State<MusicFolderScreen> {
  /// Whether the automatic scan was already asked for.
  var _scanRequested = false;

  @override
  void initState() {
    super.initState();
    // Finding the music is the whole point of this step: start the device scan
    // on its own instead of waiting for a tap.
    if (widget.canScanDevice) _scanDevice();
  }

  void _scanDevice() {
    _scanRequested = true;
    unawaited(widget.onScanDevice());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = widget.tracks.value ?? const <Track>[];
    final progress = widget.scanProgress.value;
    final failure = widget.tracks.error;
    final deviceMode = widget.canScanDevice;
    // Without a first progress event the device scan is still asking for the
    // permission, so the screen keeps the busy state instead of flashing the
    // empty library.
    final scanning =
        failure == null &&
        (progress != null
            ? !progress.isComplete
            : deviceMode && _scanRequested);

    final String primaryLabel;
    final VoidCallback onPrimary;
    final String? secondaryLabel;
    final VoidCallback? onSecondary;
    final String? notice;

    if (failure != null) {
      primaryLabel = l10n.onboardingRetry;
      onPrimary = deviceMode ? _scanDevice : widget.onScanFolder;
      secondaryLabel = l10n.onboardingMusicSkipForNow;
      onSecondary = widget.onNext;
      notice = failure is PermissionFailure
          ? l10n.onboardingMusicPermissionDenied
          : l10n.onboardingMusicError;
    } else if (scanning) {
      primaryLabel = l10n.onboardingMusicScanning;
      onPrimary = deviceMode ? _scanDevice : widget.onScanFolder;
      secondaryLabel = null;
      onSecondary = null;
      notice = null;
    } else if (library.isNotEmpty) {
      primaryLabel = l10n.onboardingContinue;
      onPrimary = widget.onNext;
      secondaryLabel = deviceMode
          ? l10n.scanDevice
          : l10n.onboardingMusicChange;
      onSecondary = deviceMode ? _scanDevice : widget.onScanFolder;
      notice = l10n.onboardingMusicReady(library.length);
    } else if (deviceMode) {
      // The scan finished without tracks: finish with an empty library or look
      // again.
      primaryLabel = l10n.onboardingContinue;
      onPrimary = widget.onNext;
      secondaryLabel = l10n.scanDevice;
      onSecondary = _scanDevice;
      notice = l10n.onboardingMusicReady(library.length);
    } else {
      primaryLabel = l10n.onboardingMusicChoose;
      onPrimary = widget.onScanFolder;
      secondaryLabel = l10n.onboardingMusicSkipForNow;
      onSecondary = widget.onNext;
      notice = null;
    }

    return OnboardingPage(
      step: OnboardingStep.music,
      icon: context.icons.folder,
      title: l10n.onboardingMusicTitle,
      body: l10n.onboardingMusicBody,
      onSkip: widget.onSkip,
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
