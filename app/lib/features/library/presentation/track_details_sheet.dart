import 'dart:async';

import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/core/utils/duration_format.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Shows the sheet with the technical details of [track].
Future<void> showTrackDetailsSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (context) => TrackDetailsSheet(track: track),
  );
}

/// Sheet with where a track comes from and how it is encoded.
///
/// Rows are only drawn when the source reported the data, so a track without
/// tags shows what it knows instead of a wall of placeholders.
class TrackDetailsSheet extends ConsumerStatefulWidget {
  /// Creates the sheet for [track].
  const new({required this.track, super.key});

  /// Track whose details are shown.
  final Track track;

  @override
  ConsumerState<TrackDetailsSheet> createState() => _TrackDetailsSheetState();
}

class _TrackDetailsSheetState extends ConsumerState<TrackDetailsSheet> {
  /// All-time plays of the track; null while the count loads.
  int? _plays;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPlays());
  }

  Future<void> _loadPlays() async {
    int plays;
    try {
      plays = await ref
          .read(libraryRepositoryProvider)
          .playCount(widget.track.id);
    } on Exception {
      plays = 0;
    }
    if (!mounted) return;
    setState(() => _plays = plays);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rows = _rows(l10n, locale, track);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            const SizedBox(height: AppSpacing.lg),
            Text(track.title, style: AppTextStyles.title),
            if (track.artist?.trim().isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  track.artist!,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            for (final row in rows)
              _DetailRow(label: row.label, value: row.value),
          ],
        ),
      ),
    );
  }

  /// Labels and values shown under the header, in display order.
  List<({String label, String value})> _rows(
    AppLocalizations l10n,
    String locale,
    Track track,
  ) {
    return [
      (label: l10n.detailFile, value: p.basename(track.sourceItemId)),
      (label: l10n.detailFolder, value: p.dirname(track.sourceItemId)),
      if (track.sampleRateHz != null &&
          track.bitrateKbps != null &&
          track.format != null)
        (
          label: l10n.detailFormat,
          value: l10n.audioQuality(
            (track.sampleRateHz! / 1000).toStringAsFixed(1),
            '${track.bitrateKbps}',
            track.format!,
          ),
        ),
      if ((track.fileSize ?? 0) > 0)
        (
          label: l10n.detailSize,
          value: formatBytes(track.fileSize!, locale: locale),
        ),
      if (track.duration != null)
        (label: l10n.detailLength, value: formatTrackDuration(track.duration)),
      if (track.dateAdded != null)
        (
          label: l10n.detailAdded,
          value: DateFormat.yMMMd(locale).format(track.dateAdded!),
        ),
      (
        label: l10n.detailPlayed,
        value: switch (_plays) {
          null => '…',
          0 => l10n.detailNever,
          final count => '$count',
        },
      ),
    ];
  }
}

/// One label/value line of the details sheet.
class _DetailRow extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppSizing.trackDetailsLabelWidth,
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
