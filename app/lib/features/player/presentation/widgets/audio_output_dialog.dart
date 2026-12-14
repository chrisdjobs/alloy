import 'dart:async';

import 'package:alloy/features/player/domain/audio_output.dart';
import 'package:alloy/features/player/presentation/audio_output_providers.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the dialog that shows where the sound comes out.
Future<void> showAudioOutputDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => const AudioOutputDialog(),
  );
}

/// Lists the available outputs and switches to the tapped one.
///
/// On system-managed hosts the list is read-only and the dialog offers the
/// system sound settings instead, which is where the route is chosen.
class AudioOutputDialog extends ConsumerStatefulWidget {
  /// Creates the dialog.
  const new({super.key});

  @override
  ConsumerState<AudioOutputDialog> createState() => _AudioOutputDialogState();
}

class _AudioOutputDialogState extends ConsumerState<AudioOutputDialog> {
  /// Output being switched to while the engine answers.
  String? _pending;

  @override
  void initState() {
    super.initState();
    // A device may have been connected since the row was built, so every open
    // asks the engine for the route it has now.
    ref.invalidate(audioOutputsProvider);
  }

  Future<void> _select(AudioOutput output) async {
    if (_pending != null || output.current) return;
    setState(() => _pending = output.id);
    final result = await ref
        .read(playbackEngineProvider)
        .setAudioOutput(output.id);
    if (!mounted) return;
    setState(() => _pending = null);
    if (result.isErr) {
      unawaited(
        AppToast.of(
          context,
          ref,
        ).show(AppLocalizations.of(context).audioOutputFailed),
      );
      return;
    }
    // The current-output flags come from the engine, so the list is read
    // again instead of guessing which row moved.
    ref.invalidate(audioOutputsProvider);
  }

  Future<void> _openSoundSettings() async {
    final opened = await ref
        .read(audioRouteChannelProvider)
        .openSoundSettings();
    if (!mounted || opened) return;
    unawaited(
      AppToast.of(
        context,
        ref,
      ).show(AppLocalizations.of(context).audioOutputSettingsFailed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(audioOutputModeProvider);
    final outputs = ref.watch(audioOutputsProvider);

    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(l10n.audioOutputTitle, style: AppTextStyles.title),
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      content: SizedBox(
        width: double.maxFinite,
        child: outputs.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(
              child: SizedBox(
                width: AppSizing.selectionDot,
                height: AppSizing.selectionDot,
                child: CircularProgressIndicator(
                  strokeWidth: AppSizing.selectionDotStroke,
                ),
              ),
            ),
          ),
          error: (_, _) => _EmptyOutputs(message: l10n.audioOutputEmpty),
          data: (list) => ListView(
            shrinkWrap: true,
            children: [
              if (mode == AudioOutputMode.systemManaged)
                _SystemHint(message: l10n.audioOutputSystemHint),
              if (list.isEmpty)
                _EmptyOutputs(message: l10n.audioOutputEmpty)
              else
                for (final output in list)
                  _OutputOption(
                    label: audioOutputLabel(l10n, output),
                    selected: output.current,
                    busy: _pending == output.id,
                    onTap: mode == AudioOutputMode.selectable && !output.current
                        ? () => unawaited(_select(output))
                        : null,
                  ),
            ],
          ),
        ),
      ),
      actions: [
        if (mode == AudioOutputMode.systemManaged)
          TextButton(
            onPressed: () => unawaited(_openSoundSettings()),
            child: Text(l10n.audioOutputSystemSettings),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

/// Note shown above a read-only list on system-managed hosts.
class _SystemHint extends StatelessWidget {
  const new({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Text(
        message,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

/// Message shown when the backend cannot list any output.
class _EmptyOutputs extends StatelessWidget {
  const new({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Text(
        message,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

/// One output of the dialog; the one in use carries a full radio.
class _OutputOption extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.busy,
    this.onTap,
  });

  final String label;
  final bool selected;
  final bool busy;

  /// Switches to this output; null when the row is only informative.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            _SelectionRadio(selected: selected, busy: busy),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: AppTextStyles.trackTitle)),
          ],
        ),
      ),
    );
  }
}

/// Radio mark of an output: hollow when off, filled when on, spinner while
/// the switch is in flight.
class _SelectionRadio extends StatelessWidget {
  const new({required this.selected, required this.busy});

  final bool selected;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    if (busy) {
      return SizedBox(
        width: AppSizing.selectionDot,
        height: AppSizing.selectionDot,
        child: CircularProgressIndicator(
          strokeWidth: AppSizing.selectionDotStroke,
          color: color,
        ),
      );
    }
    return Container(
      width: AppSizing.selectionDot,
      height: AppSizing.selectionDot,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? color : AppColors.textMuted,
          width: AppSizing.selectionDotStroke,
        ),
      ),
      child: selected
          ? Container(
              width: AppSizing.selectionDot / 2,
              height: AppSizing.selectionDot / 2,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            )
          : null,
    );
  }
}
