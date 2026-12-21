import 'dart:async';

import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/settings/domain/accent_resolution.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/settings_labels.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/features/settings/presentation/widgets/widget_preview.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Android home-screen widget appearance: live preview, shape, background,
/// play button, cover, previous and next, and time.
class WidgetAppearanceScreen extends ConsumerWidget {
  /// Creates the widget appearance screen for the current playback.
  const new({
    required this.track,
    required this.playing,
    required this.position,
    required this.duration,
    super.key,
  });

  /// Track the preview mirrors; null shows the sample track.
  final Track? track;

  /// Whether playback is running.
  final bool playing;

  /// Elapsed time of [track].
  final Duration position;

  /// Length reported by the engine; null falls back to [track]'s own length.
  final Duration? duration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final preset = ref.watch(activeGradientPresetProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final artworkRef = track?.artworkRef;
    final coverVisual = artworkRef == null
        ? null
        : ref
              .watch(
                artworkVisualProvider((
                  artworkRef: artworkRef,
                  size: ArtworkSize.large,
                )),
              )
              .value;
    // Same resolution the widget bridge mirrors, so the preview matches the
    // widget the listener gets.
    final accent = Color(
      resolveAccentArgb(
        source: settings.accentSource,
        presetAccent: preset.accent.toARGB32(),
        defaultAccent: AppColors.accent.toARGB32(),
        accentArgb: settings.accentArgb,
        coverAccent: coverVisual?.accentColorArgb,
      ),
    );

    return SettingsSubScreen(
      title: l10n.widgetTitle,
      children: [
        const SizedBox(height: AppSpacing.xl),
        WidgetPreview(
          options: (
            shape: settings.widgetShape,
            background: settings.widgetBackground,
            playButton: settings.widgetPlayButton,
            accent: accent,
            coverEnabled: settings.widgetCoverEnabled,
            previousNextEnabled: settings.widgetPreviousNextEnabled,
            timeEnabled: settings.widgetTimeEnabled,
          ),
          track: track,
          playing: playing,
          position: position,
          duration: duration,
        ),
        SettingsSection(title: l10n.shapeSection),
        _ChoiceWrap(
          children: [
            for (final shape in WidgetShape.values)
              AppChoiceChip(
                label: widgetShapeName(l10n, shape),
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
                label: widgetBackgroundName(l10n, background),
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

/// Localized name of a widget [button].
String _playButtonName(AppLocalizations l10n, WidgetPlayButton button) {
  return switch (button) {
    WidgetPlayButton.white => l10n.widgetPlayWhite,
    WidgetPlayButton.accent => l10n.widgetPlayAccent,
  };
}
