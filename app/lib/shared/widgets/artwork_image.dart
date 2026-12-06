import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/no_cover_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Rounded cover image used everywhere a track shows artwork.
///
/// Rendering falls back to the shared [NoCoverTile] while a cover loads, when
/// the track has none, or when extraction fails: a missing cover is a normal
/// state, not an error screen.
class ArtworkImage extends ConsumerStatefulWidget {
  /// Shows the cover behind [artworkRef] at [size] logical pixels.
  const new({
    required this.artworkRef,
    this.size = AppSizing.coverRow,
    this.borderRadius = AppRadii.artwork,
    super.key,
  });

  /// Cover to show; null renders the no-cover tile.
  final ArtworkRef? artworkRef;

  /// Width and height of the square.
  final double size;

  /// Corner radius of the tile.
  final BorderRadius borderRadius;

  /// Above this size the large cache variant is used.
  static const double _largeThreshold = 96;

  @override
  ConsumerState<ArtworkImage> createState() => _ArtworkImageState();
}

class _ArtworkImageState extends ConsumerState<ArtworkImage> {
  /// Counts the visuals shown so far; keys the switcher entries.
  ///
  /// The switcher derives each entry key from the child key, so repeating a
  /// constant key (the no-cover tile, or the same cover bytes) while an older
  /// entry still fades out crashes with duplicate keys. A fresh key per visual
  /// change is unique by construction, and the counter only moves when the
  /// visual does, so unrelated rebuilds never start a fade.
  var _change = 0;
  Object? _shown;

  @override
  Widget build(BuildContext context) {
    final reference = widget.artworkRef;
    final visual = reference == null
        ? null
        : ref
              .watch(
                artworkVisualProvider((
                  artworkRef: reference,
                  size: widget.size > ArtworkImage._largeThreshold
                      ? ArtworkSize.large
                      : ArtworkSize.small,
                )),
              )
              .value;

    // Covers compare by identity and refs by value: either way the key only
    // changes when the picture on screen changes.
    final shown = visual?.cover ?? reference;
    if (shown != _shown) {
      _shown = shown;
      _change += 1;
    }
    final key = ValueKey(_change);

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: visual == null
                ? NoCoverTile(key: key, size: widget.size)
                : Image.memory(
                    visual.cover,
                    key: key,
                    width: widget.size,
                    height: widget.size,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    cacheWidth:
                        (widget.size * MediaQuery.devicePixelRatioOf(context))
                            .round(),
                    errorBuilder: (context, error, stackTrace) =>
                        NoCoverTile(size: widget.size),
                  ),
          ),
        ),
      ),
    );
  }
}
