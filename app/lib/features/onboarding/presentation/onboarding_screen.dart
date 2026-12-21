import 'dart:async';

import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/onboarding/domain/onboarding_step.dart';
import 'package:alloy/features/onboarding/presentation/accent_screen.dart';
import 'package:alloy/features/onboarding/presentation/done_screen.dart';
import 'package:alloy/features/onboarding/presentation/music_folder_screen.dart';
import 'package:alloy/features/onboarding/presentation/notifications_screen.dart';
import 'package:alloy/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:alloy/features/onboarding/presentation/tips_screen.dart';
import 'package:alloy/features/onboarding/presentation/welcome_screen.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Hosts the onboarding screens and leaves for Home once they finish.
class OnboardingScreen extends ConsumerWidget {
  /// Creates the onboarding flow.
  const new({
    required this.tracks,
    required this.scanProgress,
    required this.settings,
    required this.canScanDevice,
    required this.onScanDevice,
    required this.onScanFolder,
    required this.onAccent,
    required this.onAccentSource,
    required this.onNotificationGranted,
    super.key,
  });

  /// Current library and its load state.
  final AsyncValue<List<Track>> tracks;

  /// Progress of the running scan, if any.
  final AsyncValue<ScanProgress> scanProgress;

  /// Current settings; feed the accent screen.
  final AppSettings settings;

  /// Whether the platform indexes the whole device for audio.
  final bool canScanDevice;

  /// Scans every audio file of the device.
  final Future<void> Function() onScanDevice;

  /// Opens the folder picker and scans the chosen folder.
  final VoidCallback onScanFolder;

  /// Picks a custom accent as ARGB.
  final ValueChanged<int> onAccent;

  /// Picks where the accent color comes from; the sources exclude each other.
  final ValueChanged<AccentSource> onAccentSource;

  /// Starts the media session after the notification permission is granted.
  final Future<void> Function() onNotificationGranted;

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    await ref.read(onboardingProvider.notifier).complete();
    if (!context.mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);
    void skip() => unawaited(_finish(context, ref));
    void finish() => unawaited(_finish(context, ref));

    final page = switch (step) {
      OnboardingStep.welcome => WelcomeScreen(onNext: notifier.next),
      OnboardingStep.tips => TipsScreen(onNext: notifier.next, onSkip: skip),
      OnboardingStep.appearance => AccentScreen(
        settings: settings,
        onAccent: onAccent,
        onAccentSource: onAccentSource,
        onNext: notifier.next,
        onSkip: skip,
      ),
      OnboardingStep.notifications => NotificationsScreen(
        onNext: notifier.next,
        onSkip: skip,
        onNotificationGranted: onNotificationGranted,
      ),
      OnboardingStep.music => MusicFolderScreen(
        tracks: tracks,
        scanProgress: scanProgress,
        canScanDevice: canScanDevice,
        onScanDevice: onScanDevice,
        onScanFolder: onScanFolder,
        onNext: notifier.next,
        onSkip: skip,
      ),
      OnboardingStep.done => DoneScreen(onFinish: finish),
    };

    return Scaffold(
      body: AnimatedSwitcher(
        duration: AppDurations.onboardingStep,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(step), child: page),
      ),
    );
  }
}
