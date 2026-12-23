import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/no_cover_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Square cover loaded from a catalog URL.
///
/// While the image downloads it shows a neutral tile with a small spinner, so
/// a cover that exists is never confused with [NoCoverTile], which is only
/// for results without a cover URL or whose image failed to load.
class DownloaderCover extends StatelessWidget {
  /// Creates a cover of [size] logical pixels.
  const new({required this.url, this.size = AppSizing.coverRow, super.key});

  /// Remote cover URL; null or empty renders the fallback.
  final String? url;

  /// Width and height of the square.
  final double size;

  @override
  Widget build(BuildContext context) {
    final source = url?.trim();
    if (source == null || source.isEmpty) return NoCoverTile(size: size);
    return ClipRRect(
      borderRadius: AppRadii.artwork,
      child: Image.network(
        source,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => NoCoverTile(size: size),
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _CoverLoadingTile(size: size),
      ),
    );
  }
}

/// Placeholder for a cover that exists and is still downloading.
class _CoverLoadingTile extends StatelessWidget {
  const new({required this.size});

  /// Width and height of the square.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.artwork,
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: size * 0.3,
        height: size * 0.3,
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
