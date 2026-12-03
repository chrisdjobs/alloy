import 'dart:async';

import 'package:alloy/app/branch_fade.dart';
import 'package:alloy/app/shell.dart';
import 'package:alloy/core/logger.dart';
import 'package:alloy/features/discover/presentation/discover_screen.dart';
import 'package:alloy/features/home/presentation/home_screen.dart';
import 'package:alloy/features/library/domain/duplicate_tracks.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/library/presentation/library_notifier.dart';
import 'package:alloy/features/library/presentation/library_screen.dart';
import 'package:alloy/features/library/presentation/lyrics_screen.dart';
import 'package:alloy/features/library/presentation/playlists_notifier.dart';
import 'package:alloy/features/library/presentation/search_screen.dart';
import 'package:alloy/features/onboarding/presentation/onboarding_screen.dart';
import 'package:alloy/features/player/presentation/media_session_provider.dart';
import 'package:alloy/features/player/presentation/player_notifier.dart';
import 'package:alloy/features/player/presentation/player_panel_provider.dart';
import 'package:alloy/features/playlists/domain/playlist.dart';
import 'package:alloy/features/settings/presentation/appearance_screen.dart';
import 'package:alloy/features/settings/presentation/audio_screen.dart';
import 'package:alloy/features/settings/presentation/equalizer_screen.dart';
import 'package:alloy/features/settings/presentation/excluded_folders_screen.dart';
import 'package:alloy/features/settings/presentation/general_screen.dart';
import 'package:alloy/features/settings/presentation/language_screen.dart';
import 'package:alloy/features/settings/presentation/music_storage_screen.dart';
import 'package:alloy/features/settings/presentation/privacy_screen.dart';
import 'package:alloy/features/settings/presentation/settings_notifier.dart';
import 'package:alloy/features/settings/presentation/settings_screen.dart';
import 'package:alloy/features/settings/presentation/track_list_screen.dart';
import 'package:alloy/features/settings/presentation/widgets/settings_sub_screen.dart';
import 'package:alloy/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the app router with one branch per top-level destination.
///
/// Branches follow `AppTab.values` order, so the shell can map a tab to its
/// branch index.
GoRouter createAppRouter({String initialLocation = '/library'}) {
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
              onScanFolder: () {
                unawaited(ref.read(libraryProvider.notifier).scanFolder());
              },
              onAccent: (argb) => unawaited(notifier.setAccent(argb)),
              onAccentFromIcon: (enabled) =>
                  unawaited(notifier.setAccentFromIcon(enabled)),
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
                          return LyricsScreen(
                            currentTrackId: currentTrackId,
                            isPlaying: isPlaying,
                            onPlay: (tracks, index) {
                              unawaited(
                                ref
                                    .read(playerProvider.notifier)
                                    .loadQueueAndPlay(tracks, index),
                              );
                            },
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
                        onSave: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context).saveComingSoon,
                              ),
                            ),
                          );
                        },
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
                        onPlay: (tracks, index) {
                          unawaited(
                            ref
                                .read(playerProvider.notifier)
                                .loadQueueAndPlay(tracks, index),
                          );
                        },
                        onShuffleAll: (tracks) {
                          unawaited(
                            ref
                                .read(playerProvider.notifier)
                                .shuffleAll(tracks),
                          );
                        },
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
                          return SearchScreen(
                            currentTrackId: currentTrackId,
                            isPlaying: isPlaying,
                            onPlay: (tracks, index) {
                              unawaited(
                                ref
                                    .read(playerProvider.notifier)
                                    .loadQueueAndPlay(tracks, index),
                              );
                            },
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
                        builder: (context, state) => panelScope(
                          child: Consumer(
                            builder: (context, ref, _) {
                              final l10n = AppLocalizations.of(context);
                              final library =
                                  ref.watch(libraryProvider).value ??
                                  const <Track>[];
                              final tracks = [
                                for (final group in duplicateGroups(library))
                                  ...group.tracks,
                              ];
                              return TrackListScreen(
                                title: l10n.duplicatesTitle,
                                emptyLabel: l10n.duplicatesEmpty,
                                tracks: tracks,
                                onPlay: (tracks, index) {
                                  unawaited(
                                    ref
                                        .read(playerProvider.notifier)
                                        .loadQueueAndPlay(tracks, index),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'not-listened',
                        builder: (context, state) => panelScope(
                          child: Consumer(
                            builder: (context, ref, _) {
                              final l10n = AppLocalizations.of(context);
                              final library =
                                  ref.watch(libraryProvider).value ??
                                  const <Track>[];
                              final neverPlayed =
                                  ref
                                      .watch(neverPlayedTrackIdsProvider)
                                      .value ??
                                  const <String>{};
                              final tracks = [
                                for (final track in library)
                                  if (neverPlayed.contains(track.id)) track,
                              ];
                              return TrackListScreen(
                                title: l10n.notListenedTitle,
                                emptyLabel: l10n.notListenedEmpty,
                                tracks: tracks,
                                onPlay: (tracks, index) {
                                  unawaited(
                                    ref
                                        .read(playerProvider.notifier)
                                        .loadQueueAndPlay(tracks, index),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'audio',
                    builder: (context, state) =>
                        panelScope(child: const AudioScreen()),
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
                    path: 'about',
                    builder: (context, state) => panelScope(
                      child: SettingsPlaceholderScreen(
                        title: AppLocalizations.of(context).aboutTitle,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'logs',
                    builder: (context, state) => panelScope(
                      child: SettingsPlaceholderScreen(
                        title: AppLocalizations.of(context).logsTitle,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Router instance for the app; kept as a provider like other services.
final routerProvider = Provider<GoRouter>((_) => createAppRouter());
