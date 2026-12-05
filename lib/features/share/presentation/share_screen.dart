import 'dart:async';

import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/share/domain/share_card.dart';
import 'package:alloy/features/share/domain/share_service_ref.dart';
import 'package:alloy/features/share/presentation/share_session.dart';
import 'package:alloy/features/share/presentation/widgets/pick_lines_sheet.dart';
import 'package:alloy/features/share/presentation/widgets/share_options.dart';
import 'package:alloy/features/share/presentation/widgets/share_preview.dart';
import 'package:alloy/features/share/presentation/widgets/share_segment_editor.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/widgets/alloy_page_header.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Editor that builds and sends the share of one track.
class ShareScreen extends ConsumerStatefulWidget {
  /// Creates the screen for [track].
  ///
  /// [startAt] is where playback was when the screen opened; the segment
  /// starts a couple of seconds before it. Null when [track] is not playing.
  const new({required this.track, this.startAt, super.key});

  /// Track that is shared.
  final Track track;

  /// Playback position when the screen opened, or null without one.
  final Duration? startAt;

  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  /// Whether the segment was already anchored to the playback position.
  ///
  /// Anchoring runs once per screen open; a listener who moves the segment
  /// afterwards must not be overridden.
  var _anchored = false;

  ShareSession get _session =>
      ref.read(shareSessionProvider(widget.track).notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = AppLocalizations.of(context);
    final tagline = l10n.shareJustFound;
    // The renderer has no context, so the localized card labels are pushed
    // here and refreshed whenever the locale changes. It has to wait for the
    // frame: writing the session during `didChangeDependencies` would modify
    // a provider while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _session.updateLabels(tagline: tagline);
      _anchorToPlayback();
    });
  }

  /// Starts the segment a couple of seconds before the point playback is at.
  ///
  /// [ShareScreen.startAt] is only set when playback is on this track, so a
  /// track opened from the library keeps the default window.
  void _anchorToPlayback() {
    if (_anchored) return;
    final startAt = widget.startAt;
    if (startAt == null) return;
    _anchored = true;
    _session.startFromPosition(startAt);
  }

  Future<void> _pickLines() async {
    final state = ref.read(shareSessionProvider(widget.track));
    final picked = await showPickLinesSheet(
      context,
      lines: state.lyrics,
      first: state.config.firstLine,
      last: state.config.lastLine,
    );
    if (!mounted || picked == null) return;
    if (picked.first < 0) {
      _session.clearLineRange();
    } else {
      _session.setLineRange(picked.first, picked.last);
    }
  }

  Future<void> _share() async {
    final outcome = await _session.share();
    if (!mounted) return;
    _report(outcome);
  }

  Future<void> _shareAudio() async {
    final outcome = await _session.shareAudio();
    if (!mounted) return;
    _report(outcome);
  }

  Future<void> _save() async {
    final outcome = await _session.save();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    if (outcome == ShareActionOutcome.done) {
      final path = ref.read(shareSessionProvider(widget.track)).savedPath;
      _show(path == null ? l10n.shareSaved : l10n.shareSavedTo(path));
      return;
    }
    _show(
      outcome == ShareActionOutcome.noAudio
          ? l10n.shareNoAudio
          : l10n.shareSaveFailed,
    );
  }

  Future<void> _copy() async {
    final state = ref.read(shareSessionProvider(widget.track));
    final artist = widget.track.artist?.trim();
    final heading = artist == null || artist.isEmpty
        ? widget.track.title
        : '${widget.track.title} — $artist';
    final text = [
      heading,
      if (state.config.card == ShareCard.lyrics)
        for (final line in state.lines)
          if (line.text.trim().isNotEmpty) line.text.trim(),
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _show(AppLocalizations.of(context).shareCopied);
  }

  void _report(ShareActionOutcome outcome) {
    final l10n = AppLocalizations.of(context);
    switch (outcome) {
      case ShareActionOutcome.failed:
        _show(l10n.shareShareFailed);
      case ShareActionOutcome.noAudio:
        _show(l10n.shareNoAudio);
      case ShareActionOutcome.done:
      case ShareActionOutcome.busy:
        break;
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(shareSessionProvider(widget.track));
    final canShare = ref.watch(shareServiceProvider).canShare;
    final duration = widget.track.duration;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AlloyPageHeader(
              title: l10n.shareSong,
              leading: IconButton(
                onPressed: () => context.pop(),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: Icon(context.icons.back, color: AppColors.textPrimary),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                children: [
                  SharePreview(
                    format: state.config.format,
                    preview: state.preview,
                    rendering: state.rendering,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ShareFormatPicker(
                    format: state.config.format,
                    card: state.config.card,
                    onFormat: _session.setFormat,
                    onCard: _session.setCard,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ShareStylePicker(
                    style: state.config.style,
                    artworkRef: widget.track.artworkRef,
                    onStyle: _session.setStyle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ShareAudioSwitch(
                    value: state.config.withAudio,
                    enabled: state.canExtractAudio,
                    onChanged: _session.setWithAudio,
                  ),
                  if (state.config.withAudio && duration != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    ShareSegmentEditor(
                      trackId: widget.track.id,
                      duration: duration,
                      config: state.config,
                      onCap: _session.setSegmentCap,
                      onStart: _session.setSegmentStart,
                      onEnd: _session.setSegmentEnd,
                      onMove: _session.moveSegment,
                    ),
                  ],
                  if (state.config.card == ShareCard.lyrics) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _LyricsSection(
                      state: state,
                      selectedCount: state.lines.length,
                      onPick: state.loadingLyrics || state.lyrics.isEmpty
                          ? null
                          : () => unawaited(_pickLines()),
                    ),
                  ],
                ],
              ),
            ),
            _ActionsBar(
              canShare: canShare,
              canAudio: state.canExtractAudio,
              withAudio: state.config.withAudio,
              busy: state.busy,
              onShare: () => unawaited(_share()),
              onShareAudio: () => unawaited(_shareAudio()),
              onSave: () => unawaited(_save()),
              onCopy: () => unawaited(_copy()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Number of chosen lines and the button that opens the picker.
class _LyricsSection extends StatelessWidget {
  const new({
    required this.state,
    required this.selectedCount,
    required this.onPick,
  });

  final ShareState state;
  final int selectedCount;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        Expanded(child: _summary(l10n)),
        const SizedBox(width: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: onPick,
          icon: Icon(context.icons.lyrics, size: AppSizing.chipIcon),
          label: Text(l10n.sharePickLines),
        ),
      ],
    );
  }

  Widget _summary(AppLocalizations l10n) {
    if (state.loadingLyrics) {
      return const SizedBox(
        width: AppSpacing.lg,
        height: AppSpacing.lg,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (state.lyrics.isEmpty) {
      return Text(
        l10n.shareNoLyrics,
        style: AppTextStyles.trackArtist.copyWith(
          color: AppColors.textSecondary,
        ),
      );
    }
    final text = state.config.hasLineRange
        ? l10n.sharePickLinesCount(selectedCount, ShareSession.maxLines)
        : l10n.shareLinesCount(selectedCount);
    return Text(
      text,
      style: AppTextStyles.trackArtist.copyWith(color: AppColors.textSecondary),
    );
  }
}

/// Primary share or save action and its secondary variants.
class _ActionsBar extends StatelessWidget {
  const new({
    required this.canShare,
    required this.canAudio,
    required this.withAudio,
    required this.busy,
    required this.onShare,
    required this.onShareAudio,
    required this.onSave,
    required this.onCopy,
  });

  final bool canShare;
  final bool canAudio;
  final bool withAudio;
  final bool busy;
  final VoidCallback onShare;
  final VoidCallback onShareAudio;
  final VoidCallback onSave;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final icons = context.icons;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: busy ? null : (canShare ? onShare : onSave),
                icon: busy
                    ? const SizedBox(
                        width: AppSpacing.lg,
                        height: AppSpacing.lg,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onAccent,
                        ),
                      )
                    : Icon(canShare ? icons.share : icons.save),
                label: Text(
                  busy
                      ? l10n.sharePreparing
                      : (canShare ? l10n.share : l10n.save),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
                children: [
                  if (canShare)
                    TextButton.icon(
                      onPressed: busy ? null : onSave,
                      icon: Icon(icons.save, size: AppSizing.chipIcon),
                      label: Text(l10n.save),
                    ),
                  TextButton.icon(
                    onPressed: busy ? null : onCopy,
                    icon: Icon(icons.duplicates, size: AppSizing.chipIcon),
                    label: Text(l10n.shareCopyText),
                  ),
                  if (canShare && canAudio && withAudio)
                    TextButton.icon(
                      onPressed: busy ? null : onShareAudio,
                      icon: Icon(icons.track, size: AppSizing.chipIcon),
                      label: Text(l10n.shareAudioFile),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
