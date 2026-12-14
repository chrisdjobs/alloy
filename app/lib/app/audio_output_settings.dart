import 'dart:async';

import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/presentation/audio_output_providers.dart';
import 'package:alloy/features/player/presentation/widgets/audio_output_dialog.dart';
import 'package:alloy/features/settings/presentation/audio_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Audio output row of the settings screen, or null where there is no route.
///
/// The settings screen never imports player presentation: the router calls
/// this builder and passes the ready row to [AudioScreen].
AudioOutputOption? audioOutputOptionFor(BuildContext context, WidgetRef ref) {
  final mode = ref.watch(audioOutputModeProvider);
  if (mode == AudioOutputMode.unsupported) return null;
  final l10n = AppLocalizations.of(context);
  final outputs =
      ref.watch(audioOutputsProvider).value ?? const <AudioOutput>[];
  AudioOutput? current;
  for (final output in outputs) {
    if (output.current) {
      current = output;
      break;
    }
  }
  return AudioOutputOption(
    subtitle: current == null
        ? l10n.audioOutputAutomatic
        : audioOutputLabel(l10n, current),
    onTap: () => unawaited(showAudioOutputDialog(context)),
  );
}
