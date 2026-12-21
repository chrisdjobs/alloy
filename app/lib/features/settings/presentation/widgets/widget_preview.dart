import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/widgets/widget_preview_card.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/artwork_visual_transition.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Appearance options the widget previews paint.
typedef WidgetPreviewOptions = ({
  WidgetShape shape,
  WidgetBackground background,
  WidgetPlayButton playButton,
  Color accent,
  bool coverEnabled,
  bool previousNextEnabled,
  bool timeEnabled,
});

/// Live mock of the Android home-screen widget.
///
/// Two previews, a wide bar and a square, paint the chosen options with the
/// current track, or with sample copy and a demo cover while nothing plays, so
/// every chip and switch on the screen shows its effect.
class WidgetPreview extends ConsumerStatefulWidget {
  /// Creates the previews for [options] and the current [track].
  const new({
    required this.options,
    required this.track,
    required this.playing,
    required this.position,
    required this.duration,
    super.key,
  });

  /// Appearance options resolved from the settings.
  final WidgetPreviewOptions options;

  /// Track to mirror; null shows the sample track.
  final Track? track;

  /// Whether playback is running.
  final bool playing;

  /// Elapsed time of the current track.
  final Duration position;

  /// Length reported by the engine; null falls back to the track's own length.
  final Duration? duration;

  @override
  ConsumerState<WidgetPreview> createState() => _WidgetPreviewState();
}

class _WidgetPreviewState extends ConsumerState<WidgetPreview>
    with ArtworkVisualTransition<WidgetPreview> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final artworkRef = track?.artworkRef;
    final visual = artworkRef == null
        ? null
        : watchArtworkVisual((artworkRef: artworkRef, size: ArtworkSize.large));
    final demo = track == null;
    final trackTitle = track?.title;
    final trackArtist = track?.artist;
    final title = trackTitle == null || trackTitle.isEmpty
        ? l10n.widgetPreviewTitle
        : trackTitle;
    final artist = trackArtist == null || trackArtist.isEmpty
        ? l10n.widgetPreviewArtist
        : trackArtist;
    final duration = widget.duration ?? track?.duration;
    // Sample times keep the time switch visible while nothing plays.
    final time = !widget.options.timeEnabled
        ? null
        : demo
        ? '1:23 / 3:45'
        : '${formatTrackDuration(widget.position)} / '
              '${formatTrackDuration(duration)}';

    Widget card({
      required double width,
      required double height,
      required bool showPreviousNext,
      required bool tall,
    }) {
      return SizedBox(
        width: width,
        height: height,
        child: WidgetPreviewCard(
          options: widget.options,
          title: title,
          artist: artist,
          time: time,
          playing: widget.playing,
          visual: visual,
          demo: demo,
          showPreviousNext: showPreviousNext,
          tall: tall,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: card(
            width: double.infinity,
            height: AppSizing.widgetPreviewBar,
            showPreviousNext: widget.options.previousNextEnabled,
            // The wide card stands for a one-row widget, which keeps the
            // text and the controls in a row.
            tall: false,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              card(
                width: AppSizing.widgetPreviewSquare,
                height: AppSizing.widgetPreviewSquare,
                // The square stands for a narrow widget, which drops the skips
                // and is tall enough to stack the controls.
                showPreviousNext: false,
                tall: true,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  l10n.widgetPreviewHint,
                  style: AppTextStyles.trackArtist.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
