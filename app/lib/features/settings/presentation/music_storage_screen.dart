import 'dart:async';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/audio_permission.dart';
import 'package:alloy/core/platform/download_folder_store.dart';
import 'package:alloy/core/utils/byte_format.dart';
import 'package:alloy/features/downloader/domain/downloader_config.dart';
import 'package:alloy/features/library/domain/duplicate_tracks.dart';
import 'package:alloy/features/library/domain/music_source.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/settings/presentation/audio_permission_provider.dart';
import 'package:alloy/features/settings/presentation/disk_space_provider.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/text_styles.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Where the library comes from: size, access, folders and cleanup.
class MusicStorageScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const new({
    required this.tracks,
    required this.neverPlayedIds,
    required this.canScanDevice,
    required this.scanProgress,
    required this.onChooseFolder,
    required this.onRescan,
    required this.onScanDevice,
    super.key,
  });

  /// Library tracks and their load state.
  final AsyncValue<List<Track>> tracks;

  /// Ids of the tracks with no counted play.
  final AsyncValue<Set<String>> neverPlayedIds;

  /// Whether the platform indexes the whole device for audio.
  final bool canScanDevice;

  /// Progress of the scan that is running, if any.
  final AsyncValue<ScanProgress> scanProgress;

  /// Opens the folder picker.
  final VoidCallback onChooseFolder;

  /// Rescans the folder chosen before.
  final VoidCallback onRescan;

  /// Scans the whole device, skipping the excluded folders.
  final Future<void> Function(Iterable<String> excludedFolders) onScanDevice;

  @override
  ConsumerState<MusicStorageScreen> createState() => _MusicStorageScreenState();
}

class _MusicStorageScreenState extends ConsumerState<MusicStorageScreen>
    with WidgetsBindingObserver {
  AudioPermissionStatus? _access;
  var _requesting = false;
  var _scanningDevice = false;
  var _pickingFolder = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_readAccess());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning from the system settings is the moment a denied permission can
    // have changed; read it again so the card reflects the new answer.
    if (state == AppLifecycleState.resumed) unawaited(_readAccess());
  }

  Future<void> _readAccess() async {
    final access = await ref.read(audioPermissionProvider).status();
    if (!mounted) return;
    setState(() => _access = access);
  }

  Future<void> _requestAccess() async {
    setState(() => _requesting = true);
    final access = await ref.read(audioPermissionProvider).request();
    if (!mounted) return;
    setState(() {
      _access = access;
      _requesting = false;
    });
    if (access == AudioPermissionStatus.granted) widget.onRescan();
  }

  Future<void> _openSettings() async {
    await ref.read(audioPermissionProvider).openSettings();
  }

  Future<void> _scanDevice() async {
    if (_scanningDevice) return;
    setState(() => _scanningDevice = true);
    try {
      await widget.onScanDevice(ref.read(settingsProvider).excludedFolders);
    } finally {
      if (mounted) setState(() => _scanningDevice = false);
    }
  }

  Future<void> _pickDownloadFolder() async {
    if (_pickingFolder) return;
    final l10n = AppLocalizations.of(context);
    final toast = AppToast.of(context, ref);
    final store = ref.read(downloadFolderStoreProvider);
    setState(() => _pickingFolder = true);
    try {
      final folder = await store.pickFolder();
      if (!mounted || folder == null) return;
      await store.persistFolder(folder);
      if (!mounted) return;
      await ref.read(settingsProvider.notifier).setDownloadFolder(folder);
    } on Object catch (error, stackTrace) {
      Logger.error(
        'Could not pick the downloads folder',
        error: error,
        stackTrace: stackTrace,
      );
      await toast.show(l10n.downloadFolderPickFailed);
    } finally {
      if (mounted) setState(() => _pickingFolder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final accent = Theme.of(context).colorScheme.primary;
    final library = widget.tracks.value;
    final tracks = library ?? const <Track>[];
    final settings = ref.watch(settingsProvider);
    final scanProgress = widget.scanProgress.value;
    final scanningDevice = _scanningDevice;
    final deviceScanSubtitle =
        scanningDevice && scanProgress != null && !scanProgress.isComplete
        ? l10n.scanDeviceProgress(
            scanProgress.filesRead,
            scanProgress.filesFound,
          )
        : l10n.scanDeviceHint;

    final groups = duplicateGroups(tracks);
    final extras = duplicateExtras(groups);
    final duplicateBytes = tracksSizeBytes(extras);
    final neverPlayed = widget.neverPlayedIds.value ?? const <String>{};
    final notListened = [
      for (final track in tracks)
        if (neverPlayed.contains(track.id)) track,
    ];
    final notListenedBytes = tracksSizeBytes(notListened);
    final freeBytes = ref.watch(freeDiskSpaceProvider).value;

    final denied =
        widget.tracks.error is PermissionFailure ||
        _access == AudioPermissionStatus.denied ||
        _access == AudioPermissionStatus.permanentlyDenied;

    final detailStyle = AppTextStyles.trackArtist.copyWith(
      color: accent,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return SettingsSubScreen(
      title: l10n.musicAndStorageTitle,
      children: [
        if (library != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              0,
            ),
            child: _StorageCard(
              size: formatBytes(tracksSizeBytes(tracks), locale: locale),
              tracks: l10n.trackCount(library.length),
              albums: l10n.albumCount(_albums(library)),
              free: freeBytes == null
                  ? null
                  : l10n.storageFreeSpace(
                      formatBytes(freeBytes, locale: locale),
                    ),
            ),
          ),
        SettingsSection(title: l10n.musicAccessSection, accent: true),
        _AccessCard(
          granted: !denied,
          requesting: _requesting,
          permanentlyDenied: _access == AudioPermissionStatus.permanentlyDenied,
          onRequest: _requestAccess,
          onOpenSettings: _openSettings,
        ),
        if (widget.canScanDevice) ...[
          SettingsSection(title: l10n.deviceScanSection, accent: true),
          SettingsRow(
            icon: context.icons.search,
            title: l10n.scanDevice,
            subtitle: deviceScanSubtitle,
            trailing: scanningDevice
                ? SizedBox.square(
                    dimension: AppSizing.inlineProgress,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accent,
                    ),
                  )
                : null,
            onTap: () => unawaited(_scanDevice()),
          ),
          SettingsRow(
            icon: context.icons.folder,
            title: l10n.excludedFoldersTitle,
            subtitle: l10n.excludedFoldersSummary(
              settings.excludedFolders.length,
            ),
            onTap: () => context.push('/settings/storage/excluded-folders'),
          ),
        ],
        SettingsSection(title: l10n.musicFolders, accent: true),
        SettingsRow(
          icon: context.icons.folder,
          title: l10n.chooseFolder,
          subtitle: l10n.chooseFolderHint,
          onTap: widget.onChooseFolder,
        ),
        SettingsRow(
          icon: context.icons.refresh,
          title: l10n.rescanLibrary,
          subtitle: l10n.rescanLibraryHint,
          onTap: widget.onRescan,
        ),
        if (losslessDownloaderEnabled) ...[
          SettingsSection(title: l10n.downloadFolderSection, accent: true),
          SettingsRow(
            icon: context.icons.downloader,
            title: l10n.downloadFolderTitle,
            subtitle: _downloadFolderLabel(settings.downloadFolder, l10n),
            trailing: _pickingFolder
                ? SizedBox.square(
                    dimension: AppSizing.inlineProgress,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accent,
                    ),
                  )
                : null,
            onTap: () => unawaited(_pickDownloadFolder()),
          ),
        ],
        SettingsSection(title: l10n.storageCleanupSection, accent: true),
        SettingsRow(
          icon: context.icons.duplicates,
          title: l10n.duplicatesTitle,
          subtitle: l10n.duplicatesSubtitle,
          detail: Text(
            extras.isEmpty
                ? l10n.duplicatesEmpty
                : l10n.duplicatesSummary(
                    extras.length,
                    formatBytes(duplicateBytes, locale: locale),
                  ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: detailStyle,
          ),
          onTap: () => context.push('/settings/storage/duplicates'),
        ),
        SettingsRow(
          icon: context.icons.notListened,
          title: l10n.notListenedTitle,
          subtitle: l10n.notListenedSubtitle,
          detail: Text(
            notListened.isEmpty
                ? l10n.notListenedEmpty
                : l10n.notListenedSummary(
                    notListened.length,
                    formatBytes(notListenedBytes, locale: locale),
                  ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: detailStyle,
          ),
          onTap: () => context.push('/settings/storage/not-listened'),
        ),
      ],
    );
  }
}

int _albums(List<Track> tracks) {
  return tracks.map((track) => track.album).whereType<String>().toSet().length;
}

/// Where the downloads land, ending in the Alloy folder that holds them.
String _downloadFolderLabel(String? folder, AppLocalizations l10n) {
  if (folder == null || folder.isEmpty) return l10n.downloadFolderDefault;
  return '${_folderLocation(folder)}/Alloy';
}

/// Readable folder shown to the listener; content URIs only expose a document
/// id, so the volume prefix and the tree wrapper are dropped.
String _folderLocation(String folder) {
  if (!folder.startsWith('content://')) return folder;
  final uri = Uri.parse(folder);
  if (uri.pathSegments.isEmpty) return folder;
  final documentId = uri.pathSegments.last;
  final separator = documentId.indexOf(':');
  if (separator < 0) return documentId;
  final path = documentId.substring(separator + 1);
  return path.isEmpty ? documentId.substring(0, separator) : path;
}

/// Surface card with the size of the local library and the free space.
class _StorageCard extends StatelessWidget {
  const new({
    required this.size,
    required this.tracks,
    required this.albums,
    this.free,
  });

  final String size;
  final String tracks;
  final String albums;
  final String? free;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.storageLibrarySize,
              style: AppTextStyles.label.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              size,
              style: AppTextStyles.headline.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.libraryStats(tracks, albums),
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (free case final free?) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                free,
                style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Read-audio permission with the action that fixes a denied status.
class _AccessCard extends StatelessWidget {
  const new({
    required this.granted,
    required this.requesting,
    required this.permanentlyDenied,
    required this.onRequest,
    required this.onOpenSettings,
  });

  final bool granted;
  final bool requesting;
  final bool permanentlyDenied;
  final VoidCallback onRequest;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Card(
        shape: granted
            ? null
            : RoundedRectangleBorder(
                borderRadius: AppRadii.card,
                side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
              ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    granted ? context.icons.check : context.icons.error,
                    color: granted ? accent : AppColors.error,
                    size: AppSizing.settingsRowIcon,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          granted
                              ? l10n.musicAccessGranted
                              : l10n.musicAccessDeniedTitle,
                          style: AppTextStyles.title,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          granted
                              ? l10n.musicAccessGrantedBody
                              : l10n.musicAccessDeniedBody,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (!granted) ...[
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: requesting
                        ? null
                        : (permanentlyDenied ? onOpenSettings : onRequest),
                    style: FilledButton.styleFrom(
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.pill,
                      ),
                      backgroundColor: accent,
                      foregroundColor: AppColors.onAccent,
                      disabledBackgroundColor: accent.withValues(alpha: 0.5),
                      disabledForegroundColor: AppColors.onAccent,
                      textStyle: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: requesting
                        ? const SizedBox.square(
                            dimension: AppSizing.inlineProgress,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onAccent,
                            ),
                          )
                        : Text(
                            permanentlyDenied
                                ? l10n.musicAccessOpenSettings
                                : l10n.musicAccessAllow,
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
