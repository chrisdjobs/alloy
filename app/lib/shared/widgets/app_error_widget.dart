import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

/// Friendly replacement for Flutter's red error screen.
///
/// Installed through `ErrorWidget.builder`, which can render outside the app
/// tree, so theme, directionality and localizations all fall back safely
/// instead of throwing a second error while reporting the first.
class AppErrorWidget extends StatefulWidget {
  /// Shows a calm message for [exception] with an [onRestart] action.
  const new({
    required this.exception,
    required this.onRestart,
    this.stackTrace,
    super.key,
  });

  /// Error that broke the widget tree.
  final Object exception;

  /// Where [exception] was thrown; shown in debug builds only.
  final StackTrace? stackTrace;

  /// Relaunches the app.
  final VoidCallback onRestart;

  @override
  State<AppErrorWidget> createState() => _AppErrorWidgetState();
}

class _AppErrorWidgetState extends State<AppErrorWidget> {
  /// Whether the debug details are expanded.
  var _showDetails = false;

  AppLocalizations _localizations(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        lookupAppLocalizations(const Locale('en'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _localizations(context);
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;

    return Directionality(
      textDirection: direction,
      // Material supplies the default text style: without an ancestor the app
      // paints debug text with a yellow double underline.
      child: Material(
        color: AppColors.background,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    context.icons.error,
                    color: AppColors.error,
                    size: AppSpacing.xxl,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.errorTitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.title.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.errorMessage,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  onPressed: widget.onRestart,
                  icon: Icon(context.icons.refresh),
                  label: Text(l10n.errorRestart),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                  ),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: AppSpacing.lg),
                  TextButton(
                    onPressed: () =>
                        setState(() => _showDetails = !_showDetails),
                    child: Text(l10n.errorDetails),
                  ),
                  if (_showDetails)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadii.card,
                      ),
                      child: Text(
                        '${widget.exception}\n${widget.stackTrace ?? ''}',
                        style: AppTextStyles.trackArtist.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
