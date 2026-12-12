import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/artwork_visual_transition.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Cover-derived background for a surface.
///
/// A tiny cover that was blurred once by the artwork pipeline is scaled up, so
/// nothing is filtered while lists scroll. Multiplying it with its dominant
/// color keeps every pixel at most as bright as the color that was darkened
/// for text contrast; the scrim darkens it further. While the next cover
/// loads the previous one stays visible, so a track change never flashes the
/// fallback.
class CoverBackdrop extends ConsumerStatefulWidget {
  /// Renders the backdrop for [artworkRef], or [fallback] without a cover.
  const new({required this.artworkRef, required this.fallback, super.key});

  /// Cover to derive the background from; null shows [fallback].
  final ArtworkRef? artworkRef;

  /// Accent-tinted placeholder shown when there is no cover.
  final Widget fallback;

  @override
  ConsumerState<CoverBackdrop> createState() => _CoverBackdropState();
}

class _CoverBackdropState extends ConsumerState<CoverBackdrop>
    with ArtworkVisualTransition<CoverBackdrop> {
  @override
  Widget build(BuildContext context) {
    final reference = widget.artworkRef;
    final visual = reference == null
        ? null
        : watchArtworkVisual((artworkRef: reference, size: ArtworkSize.small));
    if (visual == null) return widget.fallback;

    final color = Color(visual.backdropColorArgb);
    // Image.color blends per draw call. ColorFiltered would open a saveLayer
    // that Impeller expands to the whole clip, painting the fill over the app.
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: color),
          ExcludeSemantics(
            child: Image.memory(
              visual.backdrop,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.low,
              color: color,
              colorBlendMode: BlendMode.multiply,
            ),
          ),
          const ColoredBox(color: AppColors.backdropScrim),
        ],
      ),
    );
  }
}
