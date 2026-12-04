import 'dart:async';

import 'package:alloy/features/home/domain/home_sections.dart';
import 'package:alloy/features/home/presentation/home_callbacks.dart';
import 'package:alloy/features/home/presentation/widgets/most_played_list.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Every played track ranked by its total number of plays.
///
/// The library stream and the play history come from the router, so this
/// feature only imports the library's domain.
class TopPlayedScreen extends StatefulWidget {
  /// Creates the ranking.
  const new({
    required this.tracks,
    required this.repository,
    required this.onPlay,
    super.key,
  });

  /// Library tracks and their load state.
  final AsyncValue<List<Track>> tracks;

  /// Source of the stored play counts.
  final LibraryRepository repository;

  /// Plays the ranking from the tapped row.
  final PlayTracksCallback onPlay;

  @override
  State<TopPlayedScreen> createState() => _TopPlayedScreenState();
}

class _TopPlayedScreenState extends State<TopPlayedScreen> {
  Map<String, int>? _counts;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCounts());
  }

  Future<void> _loadCounts() async {
    // The epoch is the lower bound, so every stored play is included.
    final counts = await widget.repository.playCounts(
      DateTime.fromMillisecondsSinceEpoch(0),
    );
    if (!mounted) return;
    setState(() => _counts = counts);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AlloyPageHeader(
            title: l10n.topPlayed,
            leading: IconButton(
              onPressed: () => context.pop(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(context.icons.back, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: switch (widget.tracks) {
              AsyncValue(hasError: true) => Center(
                child: Text(
                  l10n.error,
                  style: AppTextStyles.body.copyWith(color: AppColors.error),
                ),
              ),
              AsyncValue(:final value?) => _body(context, value),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, List<Track> tracks) {
    final l10n = AppLocalizations.of(context);
    final counts = _counts;
    if (counts == null) return const Center(child: CircularProgressIndicator());

    final entries = mostPlayed(tracks, counts, limit: tracks.length);
    if (entries.isEmpty) {
      return Center(
        child: Text(
          l10n.topPlayedEmpty,
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    final queue = [for (final entry in entries) entry.track];
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      itemCount: entries.length,
      itemBuilder: (context, index) => MostPlayedRow(
        rank: index + 1,
        entry: entries[index],
        onTap: () => widget.onPlay(queue, index),
      ),
    );
  }
}
