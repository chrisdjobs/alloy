import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:alloy/shared/widgets/preset_glow.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Home header: the page title over the active preset's glow, then quick
/// actions.
///
/// The glow is part of the scrollable content, so it scrolls away with the
/// content. Its box is taller than the header so [PresetGlow]'s vertical fade
/// has room to reach zero; the carousels below paint over it, they never
/// replace it.
class HomeHeader extends ConsumerWidget {
  /// Creates the header with [quickActions] under the title.
  const new({
    required this.title,
    this.quickActions = const [],
    this.gradientFromCover = false,
    this.coverColorArgb,
    super.key,
  });

  /// Page title.
  final String title;

  /// Shortcut cards; the row is omitted when empty.
  final List<Widget> quickActions;

  /// Whether the glow takes the playing track's cover color instead of the
  /// active app icon preset.
  final bool gradientFromCover;

  /// Accent of the playing track's cover; null keeps the preset glow.
  final int? coverColorArgb;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preset = ref.watch(activeGradientPresetProvider);
    final coverColor = coverColorArgb;
    final layers = gradientFromCover && coverColor != null
        ? _coverGlow(Color(coverColor))
        : preset.glow;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: AppSizing.homeGlowHeight,
          child: PresetGlow(layers: layers),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(bottom: false, child: AlloyPageHeader(title: title)),
            if (quickActions.isEmpty)
              const SizedBox(height: AppSpacing.lg)
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < quickActions.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.md),
                      Expanded(child: quickActions[i]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ],
        ),
      ],
    );
  }
}

/// Glow layers derived from a single cover [color].
///
/// Mirrors the preset's two-layer wash: a strong layer on the left and a
/// softer one on the right in a nearby hue, so a cover header keeps the shape
/// of the icon glow.
List<RadialGradient> _coverGlow(Color color) {
  final hsl = HSLColor.fromColor(color);
  final shifted = hsl.withHue((hsl.hue + 32) % 360).toColor();

  return [
    RadialGradient(
      center: const Alignment(-0.4, -0.58),
      radius: 1.04,
      colors: [
        color.withValues(alpha: 0.54),
        color.withValues(alpha: 0.18),
        color.withValues(alpha: 0),
      ],
      stops: const [0, 0.5, 1],
    ),
    RadialGradient(
      center: const Alignment(0.65, -0.26),
      radius: 0.66,
      colors: [
        shifted.withValues(alpha: 0.3),
        shifted.withValues(alpha: 0.11),
        shifted.withValues(alpha: 0),
      ],
      stops: const [0, 0.6, 1],
    ),
  ];
}

/// Dark shortcut card with an accent icon and a label.
class QuickAccessCard extends StatelessWidget {
  /// Creates the card.
  const new({
    required this.label,
    required this.icon,
    required this.onTap,
    super.key,
  });

  /// Label under the icon.
  final String label;

  /// Accent glyph.
  final IconData icon;

  /// Action of the card.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadii.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: AppSizing.quickAccessHeight,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 24, color: accent),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
