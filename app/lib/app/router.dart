import 'dart:async';

import 'package:alloy/app/audio_output_settings.dart';
import 'package:alloy/app/branch_fade.dart';
import 'package:alloy/app/player_segment_preview.dart';
import 'package:alloy/app/shell.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/features/discover/presentation/discover_screen.dart';
import 'package:alloy/features/downloader/domain/downloader_config.dart';
import 'package:alloy/features/downloader/presentation/downloader_screen.dart';
import 'package:alloy/features/home/presentation/home_screen.dart';
import 'package:alloy/features/home/presentation/top_played_screen.dart';
import 'package:alloy/features/library/domain/album.dart';
import 'package:alloy/features/library/domain/artist.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/album_edit_screen.dart';
import 'package:alloy/features/library/presentation/artist_edit_screen.dart';
import 'package:alloy/features/library/presentation/duplicates_screen.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_screen.dart';
import 'package:alloy/features/library/presentation/lyrics_screen.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/search_screen.dart';
import 'package:alloy/features/library/presentation/track_edit_screen.dart';
import 'package:alloy/features/onboarding/presentation/onboarding_screen.dart';
import 'package:alloy/features/player/presentation/media_session_provider.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/player/presentation/player_panel_provider.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/features/profile_backup/presentation/profile_export_screen.dart';
import 'package:alloy/features/profile_backup/presentation/profile_import_screen.dart';
import 'package:alloy/features/settings/presentation/about_screen.dart';
import 'package:alloy/features/settings/presentation/appearance_screen.dart';
import 'package:alloy/features/settings/presentation/audio_screen.dart';
import 'package:alloy/features/settings/presentation/equalizer_screen.dart';
import 'package:alloy/features/settings/presentation/excluded_folders_screen.dart';
import 'package:alloy/features/settings/presentation/general_screen.dart';
import 'package:alloy/features/settings/presentation/home_appearance_screen.dart';
import 'package:alloy/features/settings/presentation/language_screen.dart';
import 'package:alloy/features/settings/presentation/music_storage_screen.dart';
import 'package:alloy/features/settings/presentation/not_listened_screen.dart';
import 'package:alloy/features/settings/presentation/privacy_screen.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/settings_screen.dart';
import 'package:alloy/features/settings/presentation/widget_appearance_screen.dart';
import 'package:alloy/features/share/presentation/share_screen.dart';
import 'package:alloy/features/updater/presentation/update_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the app router with one branch per top-level destination.
///
/// Branches follow `AppTab.values` order, so the shell can map a tab to its
/// branch index. [skipInitialScanOnHome] is set on a first install, where the
/// onboarding already scanned the device, so Home does not run the rescan.
GoRouter createAppRouter({
  String initialLocation = '/library',
  bool skipInitialScanOnHome = false,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final settings = ref.watch(settingsProvider);
            final notifier = ref.read(settingsProvider.notifier);
            return OnboardingScreen(
              tracks: ref.watch(libraryProvider),
              scanProgress: ref.watch(scanProgressProvider),
              settings: settings,
              canScanDevice: ref
                  .read(libraryRepositoryProvider)
                  .supportsDeviceScan,
              onScanDevice: () {
                final excluded = ref.read(settingsProvider).excludedFolders;
                return ref
                    .read(libraryProvider.notifier)
                    .scanDevice(excludedFolders: excluded);
              },
              onScanFolder: () {
                unawaited(ref.read(libraryProvider.notifier).scanFolder());
              },
              onAccent: (argb) => unawaited(notifier.setAccent(argb)),
              onAccentSource: (source) =>
                  unawaited(notifier.setAccentSource(source)),
              onNotificationGranted: () async {
                try {
                  final engine = await ref.read(mediaSessionProvider).start();
                  if (engine == null) return;
                  final previous = ref
                      .read(playbackEngineHolderProvider.notifier)
                      .replace(engine);
                  await previous.dispose();
                } on Exception catch (error, stackTrace) {
                  Logger.error(
                    'Could not start the media session',
                    error: error,
                    stackTrace: stackTrace,
                  );
                }
              },
            );
          },
        ),
      ),
      // The editor covers the whole shell, so the bottom bar and the player
      // stay out of the way while the listener types.
      GoRoute(
        path: '/track-edit',
        builder: (context, state) => switch (state.extra) {
          final Track track => TrackEditScreen(track: track),
          _ => const Scaffold(),
        },
      ),
      GoRoute(
        path: '/artist-edit',
        builder: (context, state) => switch (state.extra) {
          final Artist artist => ArtistEditScreen(artist: artist),
          _ => const Scaffold(),
        },
      ),
      GoRoute(
        path: '/album-edit',
        builder: (context, state) => switch (state.extra) {
          final Album album => AlbumEditScreen(album: album),
          _ => const Scaffold(),
        },
      ),
      StatefulShellRoute(
        navigatorContainerBuilder: fadeBranchContainer,
        builder: (context, state, navigationShell) =>
            AdaptiveShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => panelScope(
                  child: Consumer(
                    builder: (context, ref, _) => HomeScreen(
                      tracks: ref.watch(libraryProvider),
                      repository: ref.watch(libraryRepositoryProvider),
                      skipInitialScan: skipInitialScanOnHome,
                      excludedFolders: ref
                          .read(settingsProvider)
                          .excludedFolders,
                      homeSections: ref.watch(
                        settingsProvider.select(
                          (settings) => settings.homeSections,
                        ),
                      ),
                      hiddenHomeSections: ref.watch(
                        settingsProvider.select(
                          (settings) => settings.hiddenHomeSections,
                        ),
                      ),
                      homeGradientFromCover: ref.watch(
                        settingsProvider.select(
                          (settings) => settings.homeGradientFromCover,
                        ),
                      ),
                      artworkRef: ref.watch(
                        playerProvider.select(
                          (state) => state.value?.track?.artworkRef,
                        ),
                      ),
                      onPlay: (tracks, index) {
                        unawaited(
                          ref
                              .read(playerProvider.notifier)
                              .loadQueueAndPlay(tracks, index),
                        );
                      },
                      onShuffleAll: (tracks) {
                        unawaited(
                          ref.read(playerProvider.notifier).shuffleAll(tracks),
                        );
                      },
                      onOpenFavorites: () {
                        ref
                            .read(playlistOpenRequestProvider.notifier)
                            .request(
                              const Playlist(
                                id: Playlist.favoritesId,
                                name: '',
                                kind: PlaylistKind.favorites,
                              ),
                            );
                        ref
                            .read(libraryTabProvider.notifier)
                            .select(LibraryTab.playlists);
                        context.go('/library');
                      },
                      onOpenTopPlayed: () => context.push('/home/top-played'),
                      onOpenLyrics: () => context.push('/home/lyrics'),
                      onChooseFolder: () {
                        unawaited(
                          ref.read(libraryProvider.notifier).scanFolder(),
                        );
                      },
                      onRetry: () => ref.invalidate(libraryProvider),
                    ),
                  ),
                ),
                routes: [
                  GoRoute(
                    path: 'top-played',
                    builder: (context, state) => panelScope(
                      child: Consumer(
                        builder: (context, ref, _) => TopPlayedScreen(
                          tracks: ref.watch(libraryProvider),
                          repository: ref.watch(libraryRepositoryProvider),
                          onPlay: (tracks, index) {
                            unawaited(
                              ref
                                  .read(playerProvider.notifier)
                                  .loadQueueAndPlay(tracks, index),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'lyrics',
                    builder: (context, state) => panelScope(
                      child: Consumer(
                        builder: (context, ref, _) {
                          final currentTrackId = ref.watch(
                            playerProvider.select(
                              (state) => state.value?.track?.id,
                            ),
                          );
                          final isPlaying = ref.watch(
                            playerProvider.select(
                              (state) => state.value?.playing ?? false,
                            ),
                          );
                          final player = ref.read(playerProvider.notifier);
                          return LyricsScreen(
                            currentTrackId: currentTrackId,
                            isPlaying: isPlaying,
                            onPlay: player.loadQueueAndPlay,
                            onPlayNext: player.playNext,
                            onAddToQueue: player.addToQueue,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (context, state) => panelScope(
                  child: Consumer(
                    builder: (context, ref, _) {
                      final player = ref.read(playerProvider.notifier);
                      final settings = ref.watch(settingsProvider);
                      final settingsNotifier = ref.read(
                        settingsProvider.notifier,
                      );
                      return DiscoverScreen(
                        tracks: ref.watch(libraryProvider),
                        playback: ref.watch(playerProvider).value,
                        repository: ref.watch(libraryRepositoryProvider),
                        onPlay: player.loadQueueAndPlay,
                        onTogglePlayPause: player.togglePlayPause,
                        onNext: () => unawaited(player.next()),
                        onPrevious: () => unawaited(player.previous()),
                        onSeek: player.seek,
                        onPause: player.pause,
                        favoriteTrackIds:
                            ref.watch(favoriteTrackIdsProvider).value ??
                            const <String>{},
                        onToggleFavorite: (trackId) => unawaited(
                          ref
                              .read(playlistsProvider.notifier)
                              .toggleFavorite(trackId),
                        ),
                        onDiveIn: () {
                          unawaited(player.seek(Duration.zero));
                          if (!(ref.read(playerProvider).value?.playing ??
                              false)) {
                            unawaited(player.togglePlayPause());
                          }
                        },
                        onOpenNowPlaying: () =>
                            ref.read(playerPanelProvider).expand(),
                        onChooseFolder: () {
                          unawaited(
                            ref.read(libraryProvider.notifier).scanFolder(),
                          );
                        },
                        onRetry: () => ref.invalidate(libraryProvider),
                        playOnOpening: settings.discoverPlayOnOpening,
                        backToMusicOnLeaving:
                            settings.discoverBackToMusicOnLeaving,
                        onPlayOnOpeningChanged: (enabled) => unawaited(
                          settingsNotifier.setDiscoverPlayOnOpening(enabled),
                        ),
                        onBackToMusicOnLeavingChanged: (enabled) => unawaited(
                          settingsNotifier.setDiscoverBackToMusicOnLeaving(
                            enabled,
                          ),
                        ),
                        onRestorePrevious: (previous) async {
                          if (previous == null ||
                              previous.originalQueue.isEmpty) {
                            return;
                          }
                          await player.loadQueueAndSeek(
                            previous.originalQueue,
                            previous.originalIndex ?? 0,
                            previous.position,
                            playing: previous.playing,
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => panelScope(
                  child: Consumer(
                    builder: (context, ref, _) {
                      final currentTrackId = ref.watch(
                        playerProvider.select(
                          (state) => state.value?.track?.id,
                        ),
                      );
                      final isPlaying = ref.watch(
                        playerProvider.select(
                          (state) => state.value?.playing ?? false,
                        ),
                      );
                      final player = ref.read(playerProvider.notifier);
                      return LibraryScreen(
                        currentTrackId: currentTrackId,
                        isPlaying: isPlaying,
                        closePanelIfOpen: () {
                          final panel = ref.read(playerPanelProvider);
                          final controller = panel.controller;
                          if (controller == null || controller.value <= 0) {
                            return false;
                          }
                          panel.collapse();
                          return true;
                        },
                        onPlay: player.loadQueueAndPlay,
                        onShuffleAll: player.shuffleAll,
                        onPlayNext: player.playNext,
                        onAddToQueue: player.addToQueue,
                      );
                    },
                  ),
                ),
                routes: [
                  GoRoute(
                    path: 'search',
                    builder: (context, state) => panelScope(
                      child: Consumer(
                        builder: (context, ref, _) {
                          final currentTrackId = ref.watch(
                            playerProvider.select(
                              (state) => state.value?.track?.id,
                            ),
                          );
                          final isPlaying = ref.watch(
                            playerProvider.select(
                              (state) => state.value?.playing ?? false,
                            ),
                          );
                          final player = ref.read(playerProvider.notifier);
                          return SearchScreen(
                            currentTrackId: currentTrackId,
                            isPlaying: isPlaying,
                            onPlay: player.loadQueueAndPlay,
                            onPlayNext: player.playNext,
                            onAddToQueue: player.addToQueue,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/downloader',
                // The branch always exists so branch indexes follow
                // `AppTab.values`; builds without the flag fall back to Home.
                redirect: (context, state) =>
                    losslessDownloaderEnabled ? null : '/home',
                builder: (context, state) =>
                    panelScope(child: const DownloaderScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => panelScope(
                  child: Consumer(
                    builder: (context, ref, _) =>
                        SettingsScreen(tracks: ref.watch(libraryProvider)),
                  ),
                ),
                routes: [
                  GoRoute(
                    path: 'appearance',
                    builder: (context, state) =>
                        panelScope(child: const AppearanceScreen()),
                    routes: [
                      GoRoute(
                        path: 'general',
                        builder: (context, state) =>
                            panelScope(child: const GeneralScreen()),
                      ),
                      GoRoute(
                        path: 'widget',
                        builder: (context, state) => panelScope(
                          child: Consumer(
                            builder: (context, ref, _) {
                              final playback = ref.watch(
                                playerProvider.select(
                                  (value) => (
                                    track: value.value?.track,
                                    playing: value.value?.playing ?? false,
                                    position:
                                        value.value?.position ?? Duration.zero,
                                    duration: value.value?.duration,
                                  ),
                                ),
                              );
                              return WidgetAppearanceScreen(
                                track: playback.track,
                                playing: playback.playing,
                                position: playback.position,
                                duration: playback.duration,
                              );
                            },
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'home',
                        builder: (context, state) =>
                            panelScope(child: const HomeAppearanceScreen()),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'language',
                    builder: (context, state) =>
                        panelScope(child: const LanguageScreen()),
                  ),
                  GoRoute(
                    path: 'storage',
                    builder: (context, state) => panelScope(
                      child: Consumer(
                        builder: (context, ref, _) => MusicStorageScreen(
                          tracks: ref.watch(libraryProvider),
                          neverPlayedIds: ref.watch(
                            neverPlayedTrackIdsProvider,
                          ),
                          canScanDevice: ref
                              .watch(libraryRepositoryProvider)
                              .supportsDeviceScan,
                          scanProgress: ref.watch(scanProgressProvider),
                          onChooseFolder: () {
                            unawaited(
                              ref.read(libraryProvider.notifier).scanFolder(),
                            );
                          },
                          onRescan: () {
                            unawaited(
                              ref.read(libraryProvider.notifier).triggerScan(),
                            );
                          },
                          onScanDevice: (excludedFolders) => ref
                              .read(libraryProvider.notifier)
                              .scanDevice(excludedFolders: excludedFolders),
                        ),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'excluded-folders',
                        builder: (context, state) =>
                            panelScope(child: const ExcludedFoldersScreen()),
                      ),
                      GoRoute(
                        path: 'duplicates',
                        builder: (context, state) =>
                            panelScope(child: const DuplicatesScreen()),
                      ),
                      GoRoute(
                        path: 'not-listened',
                        builder: (context, state) => panelScope(
                          child: Consumer(
                            builder: (context, ref, _) => NotListenedScreen(
                              tracks: ref.watch(libraryProvider),
                              passedIds: ref.watch(passedTrackIdsProvider),
                              unfinishedIds: ref.watch(
                                unfinishedTrackIdsProvider,
                              ),
                              onDelete: (tracks) => ref
                                  .read(libraryRepositoryProvider)
                                  .deleteTracks(tracks),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'audio',
                    builder: (context, state) => panelScope(
                      child: Consumer(
                        builder: (context, ref, _) => AudioScreen(
                          audioOutput: audioOutputOptionFor(context, ref),
                        ),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'equalizer',
                        builder: (context, state) =>
                            panelScope(child: const EqualizerScreen()),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'privacy',
                    builder: (context, state) =>
                        panelScope(child: const PrivacyScreen()),
                  ),
                  GoRoute(
                    path: 'backup/export',
                    builder: (context, state) =>
                        panelScope(child: const ProfileExportScreen()),
                  ),
                  GoRoute(
                    path: 'backup/import',
                    builder: (context, state) =>
                        panelScope(child: const ProfileImportScreen()),
                  ),
                  GoRoute(
                    path: 'about',
                    builder: (context, state) =>
                        panelScope(child: const AboutScreen()),
                  ),
                  GoRoute(
                    path: 'updates',
                    builder: (context, state) =>
                        panelScope(child: const UpdateScreen()),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/share',
        builder: (context, state) {
          final track = state.extra;
          // The screen is only reachable from the player and the library,
          // which always pass the track they are showing.
          if (track is! Track) return const SizedBox.shrink();
          return Consumer(
            builder: (context, ref, _) {
              final playback = ref.read(playerProvider).value;
              final engine = ref.read(playbackEngineProvider);
              final onTrack = playback?.track?.id == track.id;
              final startAt = onTrack ? playback?.position : null;
              return ShareScreen(
                track: track,
                startAt: startAt,
                segmentPreview: ref.read(segmentPreviewProvider),
                livePosition: onTrack ? engine.positionStream : null,
                liveTrack: onTrack ? engine.currentTrackStream : null,
              );
            },
          );
        },
      ),
    ],
  );
}

/// Router instance for the app; kept as a provider like other services.
final routerProvider = Provider<GoRouter>((_) => createAppRouter());
