import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Track title, artist and optional time, like the widget's text block.
class WidgetPreviewText extends StatelessWidget {
  /// Creates the text block.
  const new({
    required this.title,
    required this.artist,
    required this.time,
    super.key,
  });

  /// Track title.
  final String title;

  /// Artist under the title; hidden when empty.
  final String artist;

  /// Elapsed and total time; null keeps the line hidden.
  final String? time;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.trackTitle.copyWith(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (artist.isNotEmpty)
          Text(
            artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.trackArtist.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        if (time case final time?)
          Text(
            time,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.playerMeta.copyWith(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}

/// Previous, play or pause, and next, painted like the widget's controls.
class WidgetPreviewControls extends StatelessWidget {
  /// Creates the controls of the preview.
  const new({
    required this.playing,
    required this.showPreviousNext,
    required this.accent,
    required this.playButton,
    super.key,
  });

  /// Whether the play button shows a pause glyph.
  final bool playing;

  /// Whether the skips fit beside the play button.
  final bool showPreviousNext;

  /// Resolved accent of the app.
  final Color accent;

  /// Play button color chosen in the settings.
  final WidgetPlayButton playButton;

  @override
  Widget build(BuildContext context) {
    final icons = context.icons;
    final buttonBackground = playButton == WidgetPlayButton.white
        ? Colors.white
        : accent;
    final buttonForeground =
        ThemeData.estimateBrightnessForColor(buttonBackground) ==
            Brightness.dark
        ? AppColors.textPrimary
        : AppColors.onAccent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showPreviousNext) ...[
          Icon(
            icons.previous,
            size: AppSizing.widgetPreviewControlIcon,
            color: AppColors.textPrimary,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Container(
          width: AppSizing.widgetPreviewPlay,
          height: AppSizing.widgetPreviewPlay,
          decoration: BoxDecoration(
            color: buttonBackground,
            shape: BoxShape.circle,
          ),
          child: Icon(
            playing ? icons.pause : icons.play,
            size: AppSizing.widgetPreviewPlayIcon,
            color: buttonForeground,
          ),
        ),
        if (showPreviousNext) ...[
          const SizedBox(width: AppSpacing.xs),
          Icon(
            icons.next,
            size: AppSizing.widgetPreviewControlIcon,
            color: AppColors.textPrimary,
          ),
        ],
      ],
    );
  }
}
