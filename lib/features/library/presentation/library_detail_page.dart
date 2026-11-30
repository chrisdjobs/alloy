import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_track_list.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/cover_gradient.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Page shared by the library details: a fixed app bar and a header (cover,
/// name and controls) that scrolls away with the list.
///
/// The app bar starts transparent, with only the back button. As the header
/// scrolls underneath it, the cover shrinks and fades, and the app bar fades in
/// its background and its title, so the list ends up with the whole viewport
/// instead of a pinned, full-size header.
///
/// When [coverArtworkRef] is provided, a cover-derived gradient is painted
/// behind the header block, fading to the background where the list starts.
class LibraryDetailPage extends StatefulWidget {
  /// Creates the page.
  const new({
    required this.title,
    required this.onBack,
    required this.cover,
    required this.header,
    required this.list,
    this.controls,
    this.coverArtworkRef,
    this.coverAspectRatio = LibraryDetailCover.aspectRatio,
    super.key,
  });

  /// Name of the playlist, album or artist.
  ///
  /// Shown in the app bar once the large title scrolls under it.
  final String title;

  /// Returns to the library tabs.
  final VoidCallback onBack;

  /// Large cover under the app bar.
  final Widget cover;

  /// Name and subtitle of the detail.
  final Widget header;

  /// Play and shuffle buttons; omitted while there is nothing to play.
  final Widget? controls;

  /// Sliver with the tracks or albums of the detail.
  final Widget list;

  /// Optional cover reference for the background gradient.
  final ArtworkRef? coverArtworkRef;

  /// Aspect ratio of the cover (width / height). Defaults to the
  /// rectangular playlist ratio (1.55); use 1.0 for square covers.
  final double coverAspectRatio;

  @override
  State<LibraryDetailPage> createState() => _LibraryDetailPageState();
}

class _LibraryDetailPageState extends State<LibraryDetailPage> {
  final _controller = ScrollController();
  final GlobalKey _appBarKey = GlobalKey();
  double _appBarHeight = 0;

  @override
  void initState() {
    super.initState();
    // The header block starts behind the floating app bar, so the cover-derived
    // gradient covers it too. Its height is only known after the first layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureAppBar());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _measureAppBar() {
    final height = _appBarKey.currentContext?.size?.height ?? 0;
    if (!mounted || height <= 0 || height == _appBarHeight) return;
    setState(() => _appBarHeight = height);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The cover collapses over its own height: it is gone exactly when it
          // slides under the app bar, which is then solid and shows the title.
          final collapseDistance =
              (constraints.maxWidth - 2 * AppSpacing.page) /
              widget.coverAspectRatio;
          final scrollView = CustomScrollView(
            controller: _controller,
            slivers: [
              SliverToBoxAdapter(
                // The gradient lives inside the header block, so it fades to
                // the background exactly where the track list starts instead of
                // tinting the rows.
                child: Stack(
                  children: [
                    if (widget.coverArtworkRef != null)
                      Positioned.fill(
                        child: CoverGradient(
                          artworkRef: widget.coverArtworkRef,
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.only(top: _appBarHeight),
                      child: _DetailHeader(
                        cover: _CollapsingCover(
                          controller: _controller,
                          collapseDistance: collapseDistance,
                          child: widget.cover,
                        ),
                        header: widget.header,
                        controls: widget.controls,
                      ),
                    ),
                  ],
                ),
              ),
              widget.list,
            ],
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              scrollView,
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: KeyedSubtree(
                  key: _appBarKey,
                  child: _DetailAppBar(
                    controller: _controller,
                    title: widget.title,
                    collapseDistance: collapseDistance,
                    onBack: widget.onBack,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Fixed app bar of a library detail.
///
/// Starts transparent, with only the back button, and fades its background and
/// title in as the header scrolls underneath.
class _DetailAppBar extends StatelessWidget {
  const new({
    required this.controller,
    required this.title,
    required this.collapseDistance,
    required this.onBack,
  });

  final ScrollController controller;
  final String title;
  final double collapseDistance;
  final VoidCallback onBack;

  /// The title waits for the scrim to darken before it starts to appear, so it
  /// is never a ghost over the cover.
  static const _titleFade = Interval(0.45, 1, curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final progress = _collapseProgress(controller, collapseDistance);
        final titleOpacity = _titleFade.transform(progress);
        // The scrim darkens faster than the title appears, so the title stays
        // readable while the cover is still passing underneath.
        final scrim = AppColors.background.withValues(
          alpha: Curves.easeOut.transform(progress),
        );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            ColoredBox(
              color: scrim,
              child: AlloyPageHeader(
                title: title,
                leading: IconButton(
                  onPressed: onBack,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: Icon(context.icons.back, color: AppColors.textPrimary),
                ),
                center: ExcludeSemantics(
                  excluding: titleOpacity == 0,
                  child: Opacity(
                    opacity: titleOpacity,
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Soft edge under the app bar, so the content fades out instead of
            // disappearing behind a hard line.
            Positioned(
              left: 0,
              right: 0,
              bottom: -AppSpacing.lg,
              height: AppSpacing.lg,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        scrim,
                        AppColors.background.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Scroll progress shared by the app bar and the cover, so both change at the
/// same rate: 0 at the top, 1 once the cover has gone under the app bar.
double _collapseProgress(ScrollController controller, double distance) {
  if (!controller.hasClients || distance <= 0) return 0;
  return (controller.offset / distance).clamp(0.0, 1.0);
}

/// Cover, title block and controls that scroll away with the list.
class _DetailHeader extends StatelessWidget {
  const new({required this.cover, required this.header, this.controls});

  final Widget cover;
  final Widget header;
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    final controls = this.controls;
    return Column(
      children: [
        cover,
        const SizedBox(height: AppSpacing.lg),
        header,
        const SizedBox(height: AppSpacing.lg),
        if (controls != null) ...[
          controls,
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

/// Cover that shrinks and fades while the page scrolls, so it recedes under the
/// app bar instead of only sliding up with the list.
class _CollapsingCover extends StatelessWidget {
  const new({
    required this.controller,
    required this.collapseDistance,
    required this.child,
  });

  final ScrollController controller;
  final double collapseDistance;
  final Widget child;

  /// Scale the cover reaches once it has scrolled out of view.
  static const double _minScale = 0.8;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final progress = _collapseProgress(controller, collapseDistance);
        return Opacity(
          opacity: 1 - progress,
          child: Transform.scale(
            scale: 1 - (1 - _minScale) * progress,
            child: child,
          ),
        );
      },
    );
  }
}

/// Wide cover block shared by the library details.
class LibraryDetailCover extends StatelessWidget {
  /// Creates the cover.
  const new({
    required this.artworkRef,
    required this.placeholder,
    this.customAspectRatio,
    super.key,
  });

  /// Width-to-height ratio of the detail cover (rectangular playlist default).
  static const double aspectRatio = 1.55;

  /// Cover to draw; null shows [placeholder] over the surface color.
  final ArtworkRef? artworkRef;

  /// Glyph shown while there is no cover.
  final IconData placeholder;

  /// Custom aspect ratio (width / height). Defaults to [aspectRatio].
  final double? customAspectRatio;

  @override
  Widget build(BuildContext context) {
    final artwork = artworkRef;
    final ratio = customAspectRatio ?? aspectRatio;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: AspectRatio(
        aspectRatio: ratio,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadii.cardLarge,
          ),
          child: artwork == null
              ? Icon(placeholder, size: 40, color: AppColors.textMuted)
              : _CoverArtwork(artworkRef: artwork),
        ),
      ),
    );
  }
}

/// Sharp version of the detail cover, filling the block.
class _CoverArtwork extends ConsumerWidget {
  const new({required this.artworkRef});

  final ArtworkRef artworkRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visual = ref
        .watch(
          artworkVisualProvider((
            artworkRef: artworkRef,
            size: ArtworkSize.large,
          )),
        )
        .value;

    if (visual == null) return const SizedBox.expand();
    return Image.memory(visual.cover, fit: BoxFit.cover, gaplessPlayback: true);
  }
}

/// Name and subtitle of a library detail, centered under the cover.
class LibraryDetailHeader extends StatelessWidget {
  /// Creates the block.
  const new({required this.title, required this.subtitle, super.key});

  /// Name of the playlist, album or artist.
  final String title;

  /// Secondary line under the name.
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Column(
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.headline.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Play and shuffle buttons of a library detail.
class LibraryDetailControls extends StatelessWidget {
  /// Creates the controls for [tracks].
  const new({
    required this.tracks,
    required this.onPlay,
    required this.onShuffleAll,
    super.key,
  });

  /// Tracks the buttons act on; null or empty disables them.
  final List<Track>? tracks;

  /// Opens the list from its first track.
  final PlayTracksCallback onPlay;

  /// Starts the list in shuffle mode.
  final ShuffleTracksCallback onShuffleAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = tracks;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: list == null || list.isEmpty
              ? null
              : () => onPlay(list, 0),
          icon: Icon(context.icons.play, size: 18),
          label: Text(l10n.play),
        ),
        const SizedBox(width: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: list == null || list.isEmpty
              ? null
              : () => onShuffleAll(list),
          icon: Icon(context.icons.shuffle, size: 18),
          label: Text(l10n.shuffle),
        ),
      ],
    );
  }
}
