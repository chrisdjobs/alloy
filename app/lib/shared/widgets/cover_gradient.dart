import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/shared/design/cover_colors.dart';
import 'package:alloy/shared/design/gradients.dart';
import 'package:alloy/shared/widgets/artwork_visual_transition.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Vertical cover-derived gradient behind a detail screen.
///
/// The background switches with the cover so the panel stays solid while the
/// next cover loads, keeping the previous color during that load instead of
/// flashing the theme accent. Without a cover at all the theme accent (the
/// color the user picked) is darkened with the same contrast rule, so text
/// stays readable.
class CoverGradient extends ConsumerStatefulWidget {
  /// Renders the gradient for [artworkRef]'s dominant color.
  const new({required this.artworkRef, super.key});

  /// Cover whose color shapes the gradient; null uses the theme accent.
  final ArtworkRef? artworkRef;

  @override
  ConsumerState<CoverGradient> createState() => _CoverGradientState();
}

class _CoverGradientState extends ConsumerState<CoverGradient>
    with ArtworkVisualTransition<CoverGradient> {
  @override
  Widget build(BuildContext context) {
    final reference = widget.artworkRef;
    final visual = reference == null
        ? null
        : watchArtworkVisual((artworkRef: reference, size: ArtworkSize.large));
    final color = visual == null
        ? Color(
            CoverColors.backdropFor(
              Theme.of(context).colorScheme.primary.toARGB32(),
            ),
          )
        : Color(visual.backdropColorArgb);

    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppGradients.coverFade(color)),
      child: const SizedBox.expand(),
    );
  }
}
