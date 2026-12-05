import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/features/share/domain/share_card.dart';
import 'package:alloy/features/share/domain/share_format.dart';
import 'package:alloy/features/share/domain/share_style.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/app_choice_chip.dart';
import 'package:alloy/shared/widgets/artwork_image.dart';
import 'package:material_ui/material_ui.dart';

/// Shape and template of the card, as two rows of chips.
class ShareFormatPicker extends StatelessWidget {
  /// Creates the picker.
  const new({
    required this.format,
    required this.card,
    required this.showLyrics,
    required this.onFormat,
    required this.onCard,
    super.key,
  });

  /// Chosen shape.
  final ShareFormat format;

  /// Chosen template.
  final ShareCard card;

  /// Whether the track has synced lyrics, so the lyrics template is offered.
  final bool showLyrics;

  /// Picked a shape.
  final ValueChanged<ShareFormat> onFormat;

  /// Picked a template.
  final ValueChanged<ShareCard> onCard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final option in ShareFormat.values)
              AppChoiceChip(
                label: switch (option) {
                  ShareFormat.story => l10n.shareFormatStory,
                  ShareFormat.square => l10n.shareFormatSquare,
                },
                selected: option == format,
                onTap: () => onFormat(option),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final option in ShareCard.values)
              if (option != ShareCard.lyrics || showLyrics)
                AppChoiceChip(
                  label: switch (option) {
                    ShareCard.cover => l10n.shareCardCover,
                    ShareCard.lyrics => l10n.shareCardLyrics,
                    ShareCard.listening => l10n.shareCardListening,
                  },
                  selected: option == card,
                  onTap: () => onCard(option),
                ),
          ],
        ),
      ],
    );
  }
}

/// Background treatments of the card, as a row of round swatches.
///
/// The swatches are approximations: the exported card derives its exact
/// palette from the cover of the track.
class ShareStylePicker extends StatelessWidget {
  /// Creates the picker.
  const new({
    required this.style,
    required this.artworkRef,
    required this.onStyle,
    super.key,
  });

  /// Chosen background.
  final ShareStyle style;

  /// Cover of the track, shown on the swatch of [ShareStyle.cover].
  final ArtworkRef? artworkRef;

  /// Picked a background.
  final ValueChanged<ShareStyle> onStyle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in ShareStyle.values)
          _StyleSwatch(
            label: switch (option) {
              ShareStyle.vivid => l10n.shareStyleVivid,
              ShareStyle.muted => l10n.shareStyleMuted,
              ShareStyle.dark => l10n.shareStyleDark,
              ShareStyle.cover => l10n.shareCardCover,
              ShareStyle.dusk => l10n.shareStyleDusk,
            },
            style: option,
            artworkRef: artworkRef,
            selected: option == style,
            onTap: () => onStyle(option),
          ),
      ],
    );
  }
}

/// One round preview of a background treatment.
class _StyleSwatch extends StatelessWidget {
  const new({
    required this.label,
    required this.style,
    required this.artworkRef,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final ShareStyle style;
  final ArtworkRef? artworkRef;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: AppSizing.iconButton / 2,
          child: Container(
            width: AppSizing.iconButton,
            height: AppSizing.iconButton,
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? accent : AppColors.outline,
                width: selected ? 2 : 1,
              ),
            ),
            child: ClipOval(child: _fill()),
          ),
        ),
      ),
    );
  }

  Widget _fill() {
    if (style == ShareStyle.cover) {
      return ArtworkImage(
        artworkRef: artworkRef,
        size: AppSizing.iconButton - 2 * AppSpacing.xs,
        borderRadius: AppRadii.pill,
      );
    }
    final colors = _previewGradients[style];
    if (colors == null) return const ColoredBox(color: AppColors.surfaceHigh);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
    );
  }
}

/// Approximate swatch colors; only the exported card derives them from cover.
const _previewGradients = <ShareStyle, List<Color>>{
  ShareStyle.vivid: [Color(0xFFFFC24B), Color(0xFF8A4B00)],
  ShareStyle.muted: [Color(0xFF9A9488), Color(0xFF3A3833)],
  ShareStyle.dark: [Color(0xFF2A2A2A), Color(0xFF0D0D0D)],
  ShareStyle.dusk: [Color(0xFF3B3F8F), Color(0xFF121430)],
};

/// Switch that decides whether the audio segment travels with the image.
class ShareAudioSwitch extends StatelessWidget {
  /// Creates the switch.
  const new({
    required this.value,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  /// Whether the segment is attached.
  final bool value;

  /// Whether the track can provide a segment at all.
  final bool enabled;

  /// Flipped the switch.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.shareWithAudio,
                style: AppTextStyles.trackTitle.copyWith(
                  color: enabled ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
              if (!enabled) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.shareNoAudio,
                  style: AppTextStyles.trackArtist.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: enabled ? onChanged : null,
          activeThumbColor: AppColors.onAccent,
          activeTrackColor: accent,
          inactiveThumbColor: AppColors.textMuted,
          inactiveTrackColor: AppColors.outline,
        ),
      ],
    );
  }
}
