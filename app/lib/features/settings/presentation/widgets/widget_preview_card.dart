import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/widgets/widget_preview.dart';
import 'package:alloy/features/settings/presentation/widgets/widget_preview_content.dart';
import 'package:alloy/shared/design/cover_colors.dart';
import 'package:alloy/shared/design/gradients.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Alpha of the veil over a full-bleed cover; mirrors the Glance widget.
const double _coverVeilAlpha = 0x99 / 255;

/// One rounded preview card painted like the native widget.
class WidgetPreviewCard extends StatelessWidget {
  /// Creates the card for [options] and the current track.
  const new({
    required this.options,
    required this.title,
    required this.artist,
    required this.time,
    required this.playing,
    required this.visual,
    required this.demo,
    required this.showPreviousNext,
    required this.tall,
    super.key,
  });

  /// Appearance options resolved from the settings.
  final WidgetPreviewOptions options;

  /// Title shown in the card.
  final String title;

  /// Artist shown under the title.
  final String artist;

  /// Elapsed and total time; null keeps the line hidden.
  final String? time;

  /// Whether the play button shows a pause glyph.
  final bool playing;

  /// Cover of the current track, when it has one.
  final ArtworkVisual? visual;

  /// Whether to paint the sample cover because nothing plays.
  final bool demo;

  /// Whether the skips fit beside the play button.
  final bool showPreviousNext;

  /// Whether the card is tall enough to stack the controls under the text.
  ///
  /// Mirrors the native widget: a low card keeps the text and the controls in
  /// a row, a tall square stacks them so the extra time line still fits.
  final bool tall;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Stack(
        fit: StackFit.expand,
        children: [_background(context), _content(context)],
      ),
    );
  }

  Widget _background(BuildContext context) {
    final visual = this.visual;
    final veilBase = visual == null
        ? Color(CoverColors.backdropFor(options.accent.toARGB32()))
        : Color(visual.backdropColorArgb);
    // Only the bar shape paints the cover across the whole card; the square
    // and edge shapes show it beside the content over the card fill.
    final barCover = options.shape == WidgetShape.bar ? _cover(context) : null;
    final Widget layer;
    switch (options.background) {
      case WidgetBackground.coverColor:
        layer = ColoredBox(color: veilBase);
      case WidgetBackground.blurredCover:
        final backdrop = visual?.backdrop;
        if (backdrop == null && !demo) {
          layer = const ColoredBox(color: AppColors.surface);
        } else {
          layer = Stack(
            fit: StackFit.expand,
            children: [
              if (backdrop != null)
                Image.memory(
                  backdrop,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.low,
                )
              else
                // No cover to blur while nothing plays; the accent wash
                // stands in for the artwork.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.accent(options.accent),
                  ),
                ),
              const ColoredBox(color: AppColors.backdropScrim),
            ],
          );
        }
      case WidgetBackground.dark:
        layer = const ColoredBox(color: AppColors.surface);
      case WidgetBackground.translucent:
        layer = ColoredBox(color: AppColors.surface.withValues(alpha: 0.6));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        layer,
        if (barCover != null) ...[
          barCover,
          ColoredBox(color: veilBase.withValues(alpha: _coverVeilAlpha)),
        ],
      ],
    );
  }

  Widget _content(BuildContext context) {
    final cover = _cover(context);
    final text = WidgetPreviewText(title: title, artist: artist, time: time);
    final controls = WidgetPreviewControls(
      playing: playing,
      showPreviousNext: showPreviousNext,
      accent: options.accent,
      playButton: options.playButton,
    );
    final row = Row(
      children: [
        Expanded(child: text),
        const SizedBox(width: AppSpacing.sm),
        controls,
      ],
    );
    final stacked = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        text,
        const Spacer(),
        Center(child: controls),
      ],
    );

    switch (options.shape) {
      case WidgetShape.bar:
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: row,
        );
      case WidgetShape.square:
        final thumb = cover == null ? null : _thumb(cover);
        if (tall) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (thumb != null) ...[
                      thumb,
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(child: text),
                  ],
                ),
                const Spacer(),
                Center(child: controls),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              if (thumb != null) ...[
                thumb,
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(child: text),
              const SizedBox(width: AppSpacing.sm),
              controls,
            ],
          ),
        );
      case WidgetShape.coverEdge:
        if (cover == null) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: tall ? stacked : row,
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            // The square preview is narrower than any real placement, so a
            // slimmer strip keeps room for the title, artist and time.
            final edge =
                constraints.maxWidth < AppSizing.widgetPreviewEdgeCompactBelow
                ? AppSizing.widgetPreviewEdgeCoverCompact
                : AppSizing.widgetPreviewEdgeCover;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: edge, child: cover),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: tall ? stacked : row,
                  ),
                ),
              ],
            );
          },
        );
    }
  }

  /// Rounded cover of the square shape, clipped like the native thumbnail.
  Widget _thumb(Widget cover) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: SizedBox(
        width: AppSizing.widgetPreviewSquircle,
        height: AppSizing.widgetPreviewSquircle,
        child: cover,
      ),
    );
  }

  /// Cover image of the preview, or the demo cover; null when switched off.
  Widget? _cover(BuildContext context) {
    if (!options.coverEnabled) return null;
    final visual = this.visual;
    if (visual != null) {
      return Image.memory(
        visual.cover,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    }
    return demo ? _DemoCover(accent: options.accent) : null;
  }
}

/// Gradient artwork with a music note used while nothing plays.
class _DemoCover extends StatelessWidget {
  const new({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final onAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? AppColors.textPrimary
        : AppColors.onAccent;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppGradients.accent(accent)),
      child: Center(
        child: Icon(
          context.icons.track,
          size: AppSizing.widgetPreviewDemoIcon,
          color: onAccent,
        ),
      ),
    );
  }
}
