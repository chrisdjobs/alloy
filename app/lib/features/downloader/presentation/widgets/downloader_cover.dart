import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/widgets/no_cover_tile.dart';
import 'package:material_ui/material_ui.dart';

/// Square cover loaded from a catalog URL.
///
/// Falls back to [NoCoverTile] while the image loads, when the catalog has no
/// cover and when the download fails.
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
            progress == null ? child : NoCoverTile(size: size),
      ),
    );
  }
}
