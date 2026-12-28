import 'dart:async';

import 'package:alloy/app/audio_bridge.dart';
import 'package:alloy/app/equalizer_bridge.dart';
import 'package:alloy/app/home_widget_bridge.dart';
import 'package:alloy/app/library_tab_bridge.dart';
import 'package:alloy/app/library_view_options_bridge.dart';
import 'package:alloy/app/open_audio_bridge.dart';
import 'package:alloy/app/router.dart';
import 'package:alloy/app/theme.dart';
import 'package:alloy/app/translation_bridge.dart';
import 'package:alloy/core/artwork/artwork_providers.dart';
import 'package:alloy/core/artwork/artwork_visual.dart';
import 'package:alloy/core/artwork/track_cover_store.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/core/platform/app_icon_switcher.dart';
import 'package:alloy/core/platform/artwork_file_exporter.dart';
import 'package:alloy/core/platform/audio_permission.dart';
import 'package:alloy/core/platform/audio_route_channel.dart';
import 'package:alloy/core/platform/dart_io_artwork_file_exporter.dart';
import 'package:alloy/core/platform/dart_io_artwork_store.dart';
import 'package:alloy/core/platform/dart_io_download_folder_store.dart';
import 'package:alloy/core/platform/dart_io_file_downloader.dart';
import 'package:alloy/core/platform/dart_io_folder_store.dart';
import 'package:alloy/core/platform/dart_io_local_audio_files.dart';
import 'package:alloy/core/platform/dart_io_local_cover_reader.dart';
import 'package:alloy/core/platform/dart_io_local_file_reader.dart';
import 'package:alloy/core/platform/dart_io_lossless_file_store.dart';
import 'package:alloy/core/platform/dart_io_platform_info.dart';
import 'package:alloy/core/platform/dart_io_temp_file_writer.dart';
import 'package:alloy/core/platform/dart_io_text_file_store.dart';
import 'package:alloy/core/platform/dart_io_user_file_saver.dart';
import 'package:alloy/core/platform/disk_space.dart';
import 'package:alloy/core/platform/download_folder_store.dart';
import 'package:alloy/core/platform/file_picker_cover_picker.dart';
import 'package:alloy/core/platform/folder_picker.dart';
import 'package:alloy/core/platform/home_widget_bridge.dart';
import 'package:alloy/core/platform/media_store_audio_files.dart';
import 'package:alloy/core/platform/media_store_file_deleter.dart';
import 'package:alloy/core/platform/method_channel_disk_space.dart';
import 'package:alloy/core/platform/method_channel_download_folder_store.dart';
import 'package:alloy/core/platform/method_channel_ringtone_setter.dart';
import 'package:alloy/core/platform/native_audio_channel.dart';
import 'package:alloy/core/platform/native_video_encoder.dart';
import 'package:alloy/core/platform/notification_permission.dart';
import 'package:alloy/core/platform/open_audio_channel.dart';
import 'package:alloy/core/platform/permission_handler_audio_permission.dart';
import 'package:alloy/core/platform/permission_handler_notification_permission.dart';
import 'package:alloy/core/platform/platform_info.dart';
import 'package:alloy/core/platform/process_disk_space.dart';
import 'package:alloy/core/platform/public_file_user_file_saver.dart';
import 'package:alloy/core/platform/ringtone_setter.dart';
import 'package:alloy/core/platform/toast_presenter.dart';
import 'package:alloy/core/platform/youtube_audio_downloader.dart';
import 'package:alloy/features/downloader/data/audius_catalog.dart';
import 'package:alloy/features/downloader/data/fma_catalog.dart';
import 'package:alloy/features/downloader/data/internet_archive_catalog.dart';
import 'package:alloy/features/downloader/data/itunes_catalog.dart';
import 'package:alloy/features/downloader/data/jamendo_catalog.dart';
import 'package:alloy/features/downloader/data/lrclib_download_lyrics.dart';
import 'package:alloy/features/downloader/data/musopen_catalog.dart';
import 'package:alloy/features/downloader/data/youtube_music_catalog.dart';
import 'package:alloy/features/downloader/presentation/downloader_notifier.dart';
import 'package:alloy/features/library/data/artwork_cache.dart';
import 'package:alloy/features/library/data/artwork_repository_impl.dart';
import 'package:alloy/features/library/data/cached_translation_service.dart';
import 'package:alloy/features/library/data/database/app_database.dart';
import 'package:alloy/features/library/data/google_translate_service.dart';
import 'package:alloy/features/library/data/library_repository_impl.dart';
import 'package:alloy/features/library/data/local_artwork_source.dart';
import 'package:alloy/features/library/data/local_lyrics_provider.dart';
import 'package:alloy/features/library/data/local_music_source.dart';
import 'package:alloy/features/library/data/lrclib_lyrics_source.dart';
import 'package:alloy/features/library/data/lyrics_repository.dart';
import 'package:alloy/features/library/data/playlist_repository_impl.dart';
import 'package:alloy/features/library/domain/library_repository.dart';
import 'package:alloy/features/library/domain/lyrics_provider_ref.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/domain/translation_service_ref.dart';
import 'package:alloy/features/library/presentation/cover_picker_provider.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/ringtone_setter_provider.dart';
import 'package:alloy/features/onboarding/data/settings_onboarding_repository.dart';
import 'package:alloy/features/onboarding/presentation/notification_permission_provider.dart';
import 'package:alloy/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:alloy/features/player/data/android_media_session.dart';
import 'package:alloy/features/player/data/audio_handler.dart';
import 'package:alloy/features/player/data/audio_service_playback_engine.dart';
import 'package:alloy/features/player/data/database/playback_database.dart';
import 'package:alloy/features/player/data/drift_playback_repository.dart';
import 'package:alloy/features/player/data/linux_playback_engine.dart';
import 'package:alloy/features/player/domain/media_session.dart';
import 'package:alloy/features/player/domain/playback_engine.dart';
import 'package:alloy/features/player/domain/playback_repository.dart';
import 'package:alloy/features/player/domain/playback_restore.dart';
import 'package:alloy/features/player/presentation/audio_output_providers.dart';
import 'package:alloy/features/player/presentation/media_session_provider.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/player/presentation/track_waveform_provider.dart';
import 'package:alloy/features/profile_backup/data/file_picker_profile_file_gateway.dart';
import 'package:alloy/features/profile_backup/data/profile_repository_impl.dart';
import 'package:alloy/features/profile_backup/presentation/profile_backup_notifier.dart';
import 'package:alloy/features/settings/data/database/settings_database.dart';
import 'package:alloy/features/settings/data/drift_settings_repository.dart';
import 'package:alloy/features/settings/domain/accent_resolution.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/presentation/audio_permission_provider.dart';
import 'package:alloy/features/settings/presentation/disk_space_provider.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/share/data/android_share_video_renderer.dart';
import 'package:alloy/features/share/data/dart_ui_share_card_renderer.dart';
import 'package:alloy/features/share/data/local_share_file_saver.dart';
import 'package:alloy/features/share/data/share_plus_gateway.dart';
import 'package:alloy/features/share/data/share_service_impl.dart';
import 'package:alloy/features/share/data/unavailable_share_gateway.dart';
import 'package:alloy/features/share/data/unavailable_share_video_renderer.dart';
import 'package:alloy/features/share/domain/share_service_ref.dart';
import 'package:alloy/features/updater/data/file_update_state_store.dart';
import 'package:alloy/features/updater/data/flutter_local_notifications_update_notifier.dart';
import 'package:alloy/features/updater/data/shared_preferences_update_notification_store.dart';
import 'package:alloy/features/updater/data/web_update_service.dart';
import 'package:alloy/features/updater/data/workmanager_update_notification_scheduler.dart';
import 'package:alloy/features/updater/domain/update_config.dart';
import 'package:alloy/features/updater/domain/update_providers.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:alloy/shared/design/gradient_presets.dart';
import 'package:alloy/shared/design/gradient_presets_provider.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:alloy/shared/design/visual_theme.dart';
import 'package:alloy/shared/toast/app_toast.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Starts the app and installs the platform-specific provider overrides.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Optional so a fresh clone without a `.env` still builds; LRCLIB has no key
  // to hide, only the base URL and the client identification.
  await dotenv.load(isOptional: true);
  _registerFontLicenses();
  // Visibility reports are coalesced every 500 ms by default, so an animation
  // that waits for one (the Home count-up) starts half a second late. At zero
  // the report lands at the end of the frame the widget becomes visible.
  VisibilityDetectorController.instance.updateInterval = Duration.zero;
  // The Linux equalizer and the speed/pitch controls share mpv's audio filter
  // chain: media_kit rewrites it on every rate or pitch change. The settings
  // accept that tradeoff, so pitch stays enabled and speed/pitch win over the
  // curve while they are off normal.
  JustAudioMediaKit.pitch = true;
  // Registers media_kit on Linux and Windows; a no-op elsewhere.
  JustAudioMediaKit.ensureInitialized();

  const platform = DartIoPlatformInfo();
  final appIconSwitcher = platform.isAndroid || platform.isLinux
      ? const MethodChannelAppIconSwitcher()
      : const NoopAppIconSwitcher();
  final database = AppDatabase();
  // Android only deletes media the app owns directly; the rest needs the
  // system confirmation, which the MediaStore deleter asks for once per batch.
  final audioFiles = platform.isAndroid
      ? const DartIoLocalAudioFiles(deleter: MediaStoreFileDeleter())
      : const DartIoLocalAudioFiles();
  final source = LocalMusicSource(
    database: database,
    files: audioFiles,
    // Only Android indexes the device; desktop keeps the folder picker.
    deviceFiles: platform.isAndroid ? const MediaStoreAudioFiles() : null,
  );
  final audioPermission = platform.isAndroid
      ? const PermissionHandlerAudioPermission()
      : const GrantedAudioPermission();
  final diskSpace = platform.isAndroid
      ? const MethodChannelDiskSpace()
      : platform.isLinux
      ? const ProcessDiskSpace()
      : const NoopDiskSpace();
  final ringtoneSetter = platform.isAndroid
      ? const MethodChannelRingtoneSetter()
      : const UnsupportedRingtoneSetter();
  // Android reports the connected outputs but keeps the routing to itself, so
  // the selector there reads the route and opens the system sound settings.
  final audioRouteChannel = platform.isAndroid
      ? const MethodChannelAudioRouteChannel()
      : const UnsupportedAudioRouteChannel();
  final toastPresenter = platform.isAndroid
      ? const MethodChannelToastPresenter()
      : const UnsupportedToastPresenter();
  // Android draws the home-screen widget with Glance; the bridge mirrors
  // playback into its preferences and receives its transport buttons.
  final homeWidgetBridge = platform.isAndroid
      ? const MethodChannelHomeWidgetBridge()
      : const UnsupportedHomeWidgetBridge();
  // Android hands Alloy the audio files other apps open with it.
  final openAudioChannel = platform.isAndroid
      ? const MethodChannelOpenAudioChannel()
      : const UnsupportedOpenAudioChannel();
  // Android decodes with MediaCodec through the app's own channel; Linux uses
  // the system ffmpeg when it exists and otherwise keeps the plain seek bar.
  final nativeAudioChannel = platform.isAndroid
      ? const MethodChannelNativeAudioChannel()
      : platform.isLinux
      ? const FfmpegCliNativeAudioChannel()
      : const UnsupportedNativeAudioChannel();
  // Android encodes the share video with MediaCodec on its own worker thread;
  // the other platforms keep the card and the audio apart.
  final nativeVideoEncoder = platform.isAndroid
      ? const MethodChannelNativeVideoEncoder()
      : const UnsupportedNativeVideoEncoder();
  // YouTube Music tracks are fetched with yt-dlp: youtubedl-android on Android
  // and the system binary on Linux. Other hosts report the download as
  // unsupported.
  final youtubeAudioDownloader = platform.isAndroid
      ? MethodChannelYoutubeAudioDownloader()
      : platform.isLinux
      ? ProcessYoutubeAudioDownloader()
      : const UnsupportedYoutubeAudioDownloader();
  // Android writes into the folder picked through the storage access framework
  // (the system grants access to SD card folders too); desktop hosts use the
  // plain directory picker.
  final downloadFolderStore = platform.isAndroid
      ? const MethodChannelDownloadFolderStore()
      : platform.isLinux
      ? const DartIoDownloadFolderStore()
      : null;
  final libraryRepository = LibraryRepositoryImpl(
    database: database,
    source: source,
    files: audioFiles,
    folderPicker: const FilePickerFolderPicker(),
    permission: audioPermission,
    folderStore: const DartIoFolderStore(),
  );
  final playlistRepository = PlaylistRepositoryImpl(database: database);
  final trackCoverStore = TrackCoverStore(
    store: DartIoArtworkStore(folder: 'track-covers', persistent: true),
  );
  final artworkRepository = ArtworkRepositoryImpl(
    cache: ArtworkCache(store: DartIoArtworkStore()),
    loadBytes: LocalArtworkSource(
      database: database,
      reader: const DartIoLocalCoverReader(),
      coverStore: trackCoverStore,
    ).coverBytes,
  );
  final artworkExporter = DartIoArtworkFileExporter();

  final settingsDatabase = SettingsDatabase();
  final settingsRepository = DriftSettingsRepository(
    database: settingsDatabase,
  );
  try {
    await settingsRepository.load();
  } on Exception catch (error, stackTrace) {
    Logger.error(
      'Could not load the settings, using defaults',
      error: error,
      stackTrace: stackTrace,
    );
  }

  final onboardingRepository = SettingsOnboardingRepository(
    settings: settingsRepository,
  );

  // The notification button is labelled in the language the app is set to,
  // read at each broadcast so a language change reaches the next track.
  String favoriteLabel(bool favorite) {
    final code = settingsRepository.current.localeCode;
    final locale = code == null
        ? WidgetsBinding.instance.platformDispatcher.locale
        : Locale(code);
    const supported = AppLocalizations.supportedLocales;
    final resolved =
        supported.any(
          (candidate) => candidate.languageCode == locale.languageCode,
        )
        ? Locale(locale.languageCode)
        : supported.first;
    final l10n = lookupAppLocalizations(resolved);
    return favorite ? l10n.unfavorite : l10n.favorite;
  }

  final notificationPermission = platform.isAndroid
      ? const PermissionHandlerNotificationPermission()
      : const GrantedNotificationPermission();
  // The daily update check exists only in the web flavor build, only on
  // Android, and only while the listener keeps the switch on. The store is
  // shared with the background isolate, so both sides agree on the last
  // announced release.
  final updateNotificationStore = updaterEnabled && platform.isAndroid
      ? SharedPreferencesUpdateNotificationStore()
      : null;
  const updateNotificationScheduler = WorkmanagerUpdateNotificationScheduler();
  final notificationGranted =
      await notificationPermission.status() ==
      NotificationPermissionStatus.granted;
  // The saved session is restored before `runApp`; a media button delivered
  // while that restore runs must wait for it instead of loading the same queue
  // into the player concurrently.
  final startupRestore = Completer<void>();
  final playbackDatabase = PlaybackDatabase();
  final playbackRepository = DriftPlaybackRepository(
    database: playbackDatabase,
  );
  try {
    await playbackRepository.load();
  } on Exception catch (error, stackTrace) {
    Logger.error(
      'Could not load the playback session, starting empty',
      error: error,
      stackTrace: stackTrace,
    );
  }

  final mediaSession = platform.isAndroid
      ? AndroidMediaSession(
          resolveUri: source.resolveUri,
          artworkRepository: artworkRepository,
          artworkExporter: artworkExporter,
          audioRoute: audioRouteChannel,
          favoriteControls: FavoriteControls(
            favoriteTrackIds: playlistRepository.favoriteTrackIdsStream(),
            toggleFavorite: playlistRepository.toggleFavorite,
            label: favoriteLabel,
          ),
          restoreQueue: () async {
            await startupRestore.future;
            return await _savedQueue(playbackRepository, libraryRepository);
          },
        )
      : const NoMediaSession();

  final engine = await _createEngine(
    platform,
    resolveUri: source.resolveUri,
    artworkRepository: artworkRepository,
    artworkExporter: artworkExporter,
    mediaSession: mediaSession,
    audioRoute: audioRouteChannel,
    notificationGranted: notificationGranted,
  );

  // Restore before `runApp` so the player already holds the saved queue when
  // the first frame renders: the mini-player shows the last track right after
  // the splash instead of appearing once an asynchronous restore finishes.
  try {
    final failure = (await restorePlaybackSession(
      engine: engine,
      session: playbackRepository.current,
      library: libraryRepository,
    )).failureOrNull;
    if (failure != null) {
      Logger.error(
        failure.message ?? 'Could not restore the playback queue',
        error: failure.cause,
        stackTrace: failure.stackTrace,
      );
    }
  } on Exception catch (error, stackTrace) {
    Logger.error(
      'Could not restore the playback session, starting empty',
      error: error,
      stackTrace: stackTrace,
    );
  } finally {
    startupRestore.complete();
  }

  if (updateNotificationStore case final store?) {
    // Register the daily check before the first frame: WorkManager keeps it
    // across restarts, and `update` makes this a cheap idempotent call. A
    // failure must not block the app; the check at app open still works.
    try {
      if (await store.notificationsEnabled()) {
        await updateNotificationScheduler.ensureRegistered();
      }
    } on Exception catch (error, stackTrace) {
      Logger.error(
        'Could not schedule the background update check',
        error: error,
        stackTrace: stackTrace,
        name: 'updater',
      );
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        playbackEngineHolderProvider.overrideWith(
          () => PlaybackEngineHolder(engine),
        ),
        playRecorderProvider.overrideWithValue(libraryRepository),
        playbackRepositoryProvider.overrideWith((ref) {
          ref.onDispose(() => unawaited(playbackDatabase.close()));
          return playbackRepository;
        }),
        trackLookupProvider.overrideWithValue(libraryRepository),
        playlistsRepositoryProvider.overrideWithValue(playlistRepository),
        artworkRepositoryProvider.overrideWithValue(artworkRepository),
        shareServiceProvider.overrideWithValue(
          ShareServiceImpl(
            renderer: const DartUiShareCardRenderer(),
            // Android encodes the card and its audio into one MP4. Linux has
            // no share sheet and keeps the PNG and the segment apart on save.
            videoRenderer: platform.isAndroid
                ? AndroidShareVideoRenderer(
                    tempFiles: const DartIoTempFileWriter(),
                    decoder: nativeAudioChannel,
                    encoder: nativeVideoEncoder,
                  )
                : const UnavailableShareVideoRenderer(),
            artwork: artworkRepository,
            resolveUri: source.resolveUri,
            files: const DartIoLocalFileReader(),
            audioChannel: nativeAudioChannel,
            // Linux cannot share files; the screen keeps only save there.
            gateway: platform.isLinux
                ? const UnavailableShareGateway()
                : const SharePlusGateway(tempFiles: DartIoTempFileWriter()),
            // Saved files go to the public Downloads folder so the gallery and
            // other apps can reach them. Other hosts keep the path_provider
            // fallback.
            saver: LocalShareFileSaver(
              saver: platform.isAndroid || platform.isLinux
                  ? const PublicFileUserFileSaver()
                  : const DartIoUserFileSaver(),
            ),
          ),
        ),
        trackCoverStoreProvider.overrideWithValue(trackCoverStore),
        coverPickerProvider.overrideWithValue(const FilePickerCoverPicker()),
        losslessFileStoreProvider.overrideWithValue(
          DartIoLosslessFileStore(
            downloadFolders:
                downloadFolderStore ?? const UnsupportedDownloadFolderStore(),
          ),
        ),
        if (downloadFolderStore != null)
          downloadFolderStoreProvider.overrideWithValue(downloadFolderStore),
        downloadFolderProvider.overrideWith((ref) {
          return ref.watch(
            settingsProvider.select((settings) => settings.downloadFolder),
          );
        }),
        youtubeAudioDownloaderProvider.overrideWith((ref) {
          final downloader = youtubeAudioDownloader;
          if (downloader is MethodChannelYoutubeAudioDownloader) {
            ref.onDispose(downloader.dispose);
          }
          return downloader;
        }),
        downloadCatalogsProvider.overrideWith((ref) {
          final client = http.Client();
          ref.onDispose(client.close);
          return [
            InternetArchiveCatalog(
              client: client,
              suggestions: ItunesCatalog(client: client),
            ),
            JamendoCatalog(
              client: client,
              clientId: dotenv.env['JAMENDO_CLIENT_ID'] ?? '',
            ),
            FmaCatalog(client: client),
            AudiusCatalog(client: client),
            MusopenCatalog(client: client),
            YoutubeMusicCatalog(client: client),
          ];
        }),
        downloadLyricsLookupProvider.overrideWith((ref) {
          final client = http.Client();
          ref.onDispose(client.close);
          return LrclibDownloadLyrics(LrclibLyricsSource(client: client));
        }),
        libraryRepositoryProvider.overrideWith((ref) {
          ref.onDispose(() {
            unawaited(libraryRepository.dispose());
            unawaited(database.close());
          });
          return libraryRepository;
        }),
        lyricsProvider.overrideWith((ref) {
          return LyricsRepository(
            local: LocalLyricsProvider(database: database),
            sources: [const LrclibLyricsSource()],
            database: database,
          );
        }),
        translationServiceProvider.overrideWithValue(
          CachedTranslationService(
            service: GoogleTranslateService(),
            database: database,
          ),
        ),
        settingsRepositoryProvider.overrideWith((ref) {
          ref.onDispose(() {
            unawaited(settingsRepository.dispose());
            unawaited(settingsDatabase.close());
          });
          return settingsRepository;
        }),
        appIconSwitcherProvider.overrideWithValue(appIconSwitcher),
        profileRepositoryProvider.overrideWithValue(
          ProfileRepositoryImpl(
            settings: settingsRepository,
            playlists: playlistRepository,
            library: libraryRepository,
            appIcons: appIconSwitcher,
          ),
        ),
        profileFileGatewayProvider.overrideWithValue(
          FilePickerProfileFileGateway(
            saver: platform.isAndroid || platform.isLinux
                ? const PublicFileUserFileSaver()
                : const DartIoUserFileSaver(),
          ),
        ),
        onboardingRepositoryProvider.overrideWithValue(onboardingRepository),
        // The updater installs APKs, so it only exists on Android and only
        // when the release workflow passed --dart-define=UPDATER_ENABLED=true
        // (web flavor). Everything else keeps the providers unset and never
        // runs this code.
        updaterEnabledProvider.overrideWithValue(
          updaterEnabled && platform.isAndroid,
        ),
        if (updaterEnabled && platform.isAndroid) ...[
          updateServiceProvider.overrideWith((ref) {
            final client = http.Client();
            ref.onDispose(client.close);
            return WebUpdateService(
              client: client,
              downloader: DartIoFileDownloader(client: client),
            );
          }),
          updateStateStoreProvider.overrideWith(
            (ref) => FileUpdateStateStore(store: DartIoTextFileStore()),
          ),
          updateNotificationStoreProvider.overrideWithValue(
            updateNotificationStore!,
          ),
          updateNotificationSchedulerProvider.overrideWithValue(
            updateNotificationScheduler,
          ),
          updateNotificationPresenterProvider.overrideWithValue(
            FlutterLocalNotificationsUpdateNotifier(),
          ),
          updateNotificationPermissionProvider.overrideWithValue(
            notificationPermission,
          ),
        ],
        audioPermissionProvider.overrideWithValue(audioPermission),
        diskSpaceProvider.overrideWithValue(diskSpace),
        ringtoneSetterProvider.overrideWithValue(ringtoneSetter),
        toastPresenterProvider.overrideWithValue(toastPresenter),
        homeWidgetBridgeProvider.overrideWithValue(homeWidgetBridge),
        openAudioChannelProvider.overrideWithValue(openAudioChannel),
        localAudioFilesProvider.overrideWithValue(audioFiles),
        nativeAudioChannelProvider.overrideWithValue(nativeAudioChannel),
        audioRouteChannelProvider.overrideWithValue(audioRouteChannel),
        notificationPermissionProvider.overrideWithValue(
          notificationPermission,
        ),
        mediaSessionProvider.overrideWithValue(mediaSession),
        activeGradientPresetProvider.overrideWith((ref) {
          final settings = ref.watch(settingsProvider);
          return AppGradientPresets.byId(settings.appIconId) ??
              AppGradientPresets.active;
        }),
        // A first launch walks through the onboarding; once it is done the app
        // opens on the destination picked in the settings (Home by default).
        // Restoring the last visited tab would land the user in an arbitrary
        // screen and make the back button leave the app from there instead of
        // returning to Home first. On a first install the onboarding already
        // scans the device, so Home skips its rescan.
        routerProvider.overrideWithValue(
          createAppRouter(
            initialLocation: onboardingRepository.isCompleted
                ? _startPath(settingsRepository.current.startTab)
                : '/onboarding',
            skipInitialScanOnHome: !onboardingRepository.isCompleted,
          ),
        ),
      ],
      child: const AlloyApp(),
    ),
  );

  if (platform.isAndroid || platform.isLinux) {
    unawaited(
      _syncAppIcon(appIconSwitcher, settingsRepository.current.appIconId),
    );
  }
}

/// Applies the saved launcher icon after a restore or a fresh install.
Future<void> _syncAppIcon(AppIconSwitcher switcher, String id) async {
  final applied = await switcher.setIcon(id);
  if (!applied) {
    Logger.warning('Could not apply the saved app icon $id');
  }
}

/// Builds the playback engine that matches [platform].
///
/// If the platform media session cannot start, playback still works without
/// notification controls instead of failing the whole app.
Future<PlaybackEngine> _createEngine(
  PlatformInfo platform, {
  required TrackUriResolver resolveUri,
  required ArtworkRepository artworkRepository,
  required ArtworkFileExporter artworkExporter,
  required MediaSession mediaSession,
  required AudioRouteChannel audioRoute,
  required bool notificationGranted,
}) async {
  try {
    return switch (platform.platform) {
      // Without the notification permission the foreground service cannot post
      // its notification, so playback starts without the media session and the
      // onboarding starts it once the user grants the permission.
      AppPlatform.android =>
        notificationGranted
            ? await mediaSession.start() ??
                  _sessionLessEngine(
                    resolveUri,
                    artworkRepository,
                    artworkExporter,
                    audioRoute,
                  )
            : _sessionLessEngine(
                resolveUri,
                artworkRepository,
                artworkExporter,
                audioRoute,
              ),
      AppPlatform.linux => await LinuxPlaybackEngine.connect(
        resolveUri: resolveUri,
        artworkRepository: artworkRepository,
        artworkExporter: artworkExporter,
      ),
      // Other platforms are not tested yet; start without a media session
      // instead of blocking them.
      AppPlatform.other => _sessionLessEngine(
        resolveUri,
        artworkRepository,
        artworkExporter,
        audioRoute,
      ),
    };
  } on Exception catch (error, stackTrace) {
    Logger.error(
      'Media session unavailable, continuing without it',
      error: error,
      stackTrace: stackTrace,
    );
    return _sessionLessEngine(
      resolveUri,
      artworkRepository,
      artworkExporter,
      audioRoute,
    );
  }
}

PlaybackEngine _sessionLessEngine(
  TrackUriResolver resolveUri,
  ArtworkRepository artworkRepository,
  ArtworkFileExporter artworkExporter,
  AudioRouteChannel audioRoute,
) {
  return AudioServicePlaybackEngine(
    handler: AlloyAudioHandler(
      resolveUri: resolveUri,
      artworkRepository: artworkRepository,
      artworkExporter: artworkExporter,
    ),
    audioRoute: audioRoute,
  );
}

/// Saved session the audio handler loads after the process is rebuilt.
Future<({List<Track> tracks, int initialIndex, Duration position})?>
_savedQueue(PlaybackRepository sessions, TrackLookup library) async {
  final session = sessions.current;
  if (session.trackIds.isEmpty) return null;
  final tracks = await library.tracksByIds(session.trackIds);
  if (tracks.isEmpty) return null;
  return (
    tracks: tracks,
    initialIndex: restoredIndex(
      session.trackIds,
      tracks,
      session.queueIndex ?? 0,
    ),
    position: Duration(milliseconds: session.positionMs),
  );
}

/// Cover accent of the playing track as a plain ARGB value, or null while
/// there is no cover visual yet.
///
/// Exposes only the [int] so Riverpod compares by value and a new artwork
/// visual with the same accent does not notify. The accent comes from the
/// artwork meta, identical for both sizes, so the small variant suffices.
final _coverAccentArgbProvider = Provider<int?>((ref) {
  final artworkRef = ref.watch(
    playerProvider.select((state) => state.value?.track?.artworkRef),
  );
  if (artworkRef == null) return null;
  return ref
      .watch(
        artworkVisualProvider((
          artworkRef: artworkRef,
          size: ArtworkSize.small,
        )),
      )
      .value
      ?.accentColorArgb;
});

/// Accent applied to the app theme, resolved as ARGB.
///
/// Watches the cover accent only when the listener picked the cover source, so
/// track changes never rebuild the root with any other source. Exposing the
/// resolved [int] skips rebuilds when the resolved color did not change (for
/// example a missing cover falling back to the current preset accent).
final _themeAccentArgbProvider = Provider<int>((ref) {
  final (source, accentArgb) = ref.watch(
    settingsProvider.select(
      (settings) => (settings.accentSource, settings.accentArgb),
    ),
  );
  final preset = ref.watch(activeGradientPresetProvider);
  final coverAccent = source == AccentSource.cover
      ? ref.watch(_coverAccentArgbProvider)
      : null;
  return resolveAccentArgb(
    source: source,
    presetAccent: preset.accent.toARGB32(),
    defaultAccent: AppColors.accent.toARGB32(),
    accentArgb: accentArgb,
    coverAccent: coverAccent,
  );
});

/// Root widget: theme, router and localization configuration.
class AlloyApp extends ConsumerWidget {
  /// Creates the root widget.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    // Applies the stored equalizer curve to the engine and follows every
    // change made on the equalizer screen; keeps speed, pitch and the lyrics
    // translation toggle in step with the stored settings too.
    ref
      ..watch(equalizerBridgeProvider)
      ..watch(audioBridgeProvider)
      ..watch(translationBridgeProvider)
      ..watch(libraryTabBridgeProvider)
      ..watch(libraryViewOptionsBridgeProvider)
      ..watch(homeWidgetBridgeSyncProvider)
      ..watch(openAudioBridgeProvider);
    final preset = ref.watch(activeGradientPresetProvider);
    final localeCode = settings.localeCode;
    final accent = Color(ref.watch(_themeAccentArgbProvider));

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.dark(
        accent: accent,
        icons: _iconSet(settings.iconPack),
        base: preset.base,
      ),
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(routerProvider),
      locale: localeCode == null ? null : Locale(localeCode),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
    );
  }
}

/// Route of the destination the app opens on.
String _startPath(AppTab tab) {
  return switch (tab) {
    AppTab.home => '/home',
    AppTab.discover => '/discover',
    AppTab.library => '/library',
    AppTab.downloader => '/downloader',
    AppTab.me => '/settings',
  };
}

/// Glyph set of [pack].
AppIconSet _iconSet(AppIconPack pack) {
  return switch (pack) {
    AppIconPack.lucide => AppIcons.lucide,
    AppIconPack.material => AppIcons.material,
  };
}

/// Adds the bundled font licenses to the app's license page.
///
/// The OFL texts ship as assets next to the fonts, so the license page shows
/// the exact files distributed with the app; nothing is fetched at runtime.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      const ['Space Grotesk'],
      await rootBundle.loadString('assets/fonts/licenses/OFL-SpaceGrotesk.txt'),
    );
    yield LicenseEntryWithLineBreaks(const [
      'Inter',
    ], await rootBundle.loadString('assets/fonts/licenses/OFL-Inter.txt'));
  });
}
