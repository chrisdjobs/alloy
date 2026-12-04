import 'dart:typed_data';

import 'package:alloy/features/share/domain/share_format.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Card preview shown while the listener edits the share.
///
/// The image is the exported PNG, scaled down: what is on screen is exactly
/// what the share carries, fonts and gradients included.
class SharePreview extends StatelessWidget {
  /// Creates the preview of [format] with the latest [preview] bytes.
  const new({
    required this.format,
    required this.preview,
    required this.rendering,
    super.key,
  });

  /// Shape of the card; sets the aspect ratio of the slot.
  final ShareFormat format;

  /// Latest rendered PNG, or null while the first one is drawn.
  final Uint8List? preview;

  /// Whether a newer preview is being drawn over the shown one.
  final bool rendering;

  /// Share of the screen height the preview may take.
  static const double _heightFactor = 0.42;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height = MediaQuery.sizeOf(context).height * _heightFactor;
    final bytes = preview;

    return SizedBox(
      height: height,
      child: Center(
        child: Semantics(
          image: true,
          label: l10n.shareSong,
          child: AspectRatio(
            aspectRatio: format.aspectRatio,
            child: ClipRRect(
              borderRadius: AppRadii.cardLarge,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: AppColors.surface),
                  if (bytes != null)
                    Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    )
                  else
                    const Center(child: CircularProgressIndicator()),
                  if (rendering && bytes != null)
                    const Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: SizedBox(
                        width: AppSpacing.lg,
                        height: AppSpacing.lg,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textPrimary,
                          backgroundColor: AppColors.backdropScrim,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
