import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/share/presentation/share_session.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the sheet that chooses the lyric lines drawn on the card.
///
/// Returns the chosen range, `(first: -1, last: -1)` when the listener cleared
/// it, or null when the sheet was dismissed without a choice.
Future<({int first, int last})?> showPickLinesSheet(
  BuildContext context, {
  required List<LyricLine> lines,
  required int first,
  required int last,
}) {
  return showModalBottomSheet<({int first, int last})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) =>
        _PickLinesSheet(lines: lines, first: first, last: last),
  );
}

/// Scrollable list of the synced lines with a first-tap/last-tap selection.
class _PickLinesSheet extends StatefulWidget {
  const new({required this.lines, required this.first, required this.last});

  final List<LyricLine> lines;
  final int first;
  final int last;

  @override
  State<_PickLinesSheet> createState() => _PickLinesSheetState();
}

class _PickLinesSheetState extends State<_PickLinesSheet> {
  static const double _rowHeight = 52;

  late int _first;
  late int _last;
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _first = widget.first;
    _last = widget.last;
    _controller = ScrollController(
      initialScrollOffset: (_first < 0 ? 0 : _first) * _rowHeight,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _isSelected(int index) =>
      _first >= 0 && index >= _first && index <= _last;

  /// Applies one tap to the range.
  ///
  /// The first tap picks a line. A tap outside the stretch extends it to the
  /// tapped line, keeping at most [ShareSession.maxLines] lines. A tap on an
  /// end shortens the stretch, and tapping the only selected line clears it.
  void _tap(int index) {
    setState(() {
      if (_first < 0) {
        _first = index;
        _last = index;
        return;
      }
      if (index < _first) {
        _first = index;
        if (_last - _first + 1 > ShareSession.maxLines) {
          _last = _first + ShareSession.maxLines - 1;
        }
        return;
      }
      if (index > _last) {
        _last = index;
        if (_last - _first + 1 > ShareSession.maxLines) {
          _first = _last - ShareSession.maxLines + 1;
        }
        return;
      }
      if (_first == _last) {
        _first = -1;
        _last = -1;
      } else if (index == _first) {
        _first++;
      } else if (index == _last) {
        _last--;
      } else {
        _first = index;
        _last = index;
      }
    });
  }

  void _done() {
    Navigator.of(context).pop((first: _first, last: _last));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = _first < 0 ? 0 : _last - _first + 1;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Container(
                width: AppSizing.sheetHandleWidth,
                height: AppSizing.sheetHandleHeight,
                decoration: const BoxDecoration(
                  color: AppColors.outline,
                  borderRadius: AppRadii.pill,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.sharePickLines,
                          style: AppTextStyles.title,
                        ),
                      ),
                      Text(
                        l10n.sharePickLinesCount(count, ShareSession.maxLines),
                        style: AppTextStyles.playerMeta.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.sharePickLinesHint,
                    style: AppTextStyles.trackArtist.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.outline),
            Expanded(
              child: widget.lines.isEmpty
                  ? Center(
                      child: Text(
                        l10n.shareNoLyrics,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _controller,
                      itemExtent: _rowHeight,
                      itemCount: widget.lines.length,
                      itemBuilder: (context, index) {
                        final line = widget.lines[index];
                        return _LineRow(
                          line: line,
                          selected: _isSelected(index),
                          onTap: () => _tap(index),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.shareLineHint,
                    style: AppTextStyles.trackArtist.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(onPressed: _done, child: Text(l10n.shareDone)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One lyric line with its timestamp.
class _LineRow extends StatelessWidget {
  const new({required this.line, required this.selected, required this.onTap});

  final LyricLine line;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final icons = context.icons;

    return InkWell(
      onTap: onTap,
      child: ColoredBox(
        color: selected ? AppColors.surfaceHigh : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              SizedBox(
                width: AppSizing.iconButton,
                child: Text(
                  formatTrackDuration(line.start),
                  style: AppTextStyles.playerMeta.copyWith(
                    color: selected ? accent : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  line.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.trackArtist.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (selected)
                Icon(icons.check, size: AppSizing.chipIcon, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}
