import 'dart:convert';
import 'dart:typed_data';

import 'package:alloy/core/failure.dart';
import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/album_sort.dart';
import 'package:alloy/features/library/domain/album_view.dart';
import 'package:alloy/features/library/domain/artist_sort.dart';
import 'package:alloy/features/library/domain/artist_view.dart';
import 'package:alloy/features/library/domain/library_tab_size.dart';
import 'package:alloy/features/library/domain/track_sort.dart';
import 'package:alloy/features/player/domain/playback_rate.dart';
import 'package:alloy/features/playlists/domain/playlist_sort.dart';
import 'package:alloy/features/profile_backup/domain/user_profile.dart';
import 'package:alloy/features/settings/domain/app_settings.dart';
import 'package:alloy/features/settings/domain/equalizer.dart';

/// JSON format of a [UserProfile].
///
/// The format is versioned on its own, so the settings rows and the profile
/// file can evolve separately. Missing or unknown values decode to the
/// [AppSettings] defaults, which stay the single source of truth for them.
abstract final class ProfileCodec {
  /// Value of the `format` field that marks a file as an Alloy profile.
  static const String formatTag = 'alloy-profile';

  /// Start of the failure message of a file from a newer build.
  static const String _newerVersionPrefix =
      'The profile was created by a newer Alloy';

  /// Whether [failure] means the file comes from a newer build.
  ///
  /// The screens use it to explain that updating Alloy is what unlocks the
  /// file, instead of calling it corrupt.
  static bool isFromNewerVersion(Failure failure) =>
      failure.message?.startsWith(_newerVersionPrefix) ?? false;

  /// Encodes [profile] as the bytes of a JSON file.
  static Uint8List encode(UserProfile profile) {
    return Uint8List.fromList(utf8.encode(jsonEncode(toJson(profile))));
  }

  /// Decodes the bytes of a profile file.
  static Result<UserProfile> decode(Uint8List bytes) {
    try {
      return decodeJson(utf8.decode(bytes));
    } on FormatException catch (error, stackTrace) {
      return Err(
        Failure.parse(
          message: 'The profile file is not valid UTF-8',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Decodes the text of a profile file.
  static Result<UserProfile> decodeJson(String source) {
    final Object? root;
    try {
      root = jsonDecode(source);
    } on FormatException catch (error, stackTrace) {
      return Err(
        Failure.parse(
          message: 'The profile file is not valid JSON',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
    final map = _asMap(root);
    if (map == null) {
      return const Err(
        Failure.parse(message: 'The profile file has no object at the root'),
      );
    }
    if (_asText(map['format']) != formatTag) {
      return const Err(
        Failure.parse(message: 'The file is not an Alloy profile'),
      );
    }
    final version = _asInt(map['version']);
    if (version == null || version < 1) {
      return const Err(
        Failure.parse(message: 'The profile file has no valid version'),
      );
    }
    if (version > userProfileVersion) {
      return Err(
        Failure.parse(message: '$_newerVersionPrefix (version $version)'),
      );
    }
    final exportedAt = DateTime.tryParse(_asText(map['exportedAt']) ?? '');
    if (exportedAt == null) {
      return const Err(
        Failure.parse(message: 'The profile file has no export date'),
      );
    }

    final statisticsJson = _asMap(map['statistics']) ?? const {};
    return Ok(
      UserProfile(
        version: version,
        exportedAt: exportedAt,
        settings: _settingsFromJson(_asMap(map['settings']) ?? const {}),
        playlists: [
          for (final item in _asList(map['playlists']) ?? const [])
            ?_playlistFromJson(item),
        ],
        favorites: [
          for (final item in _asList(map['favorites']) ?? const [])
            ?_trackRefFromJson(item),
        ],
        statistics: ProfileStatistics(
          tracks: [
            for (final item in _asList(statisticsJson['tracks']) ?? const [])
              ?_trackRefFromJson(item),
          ],
          plays: [
            for (final item in _asList(statisticsJson['plays']) ?? const [])
              ?_playFromJson(item),
          ],
        ),
        lyrics: [
          for (final item in _asList(map['lyrics']) ?? const [])
            ?_lyricsFromJson(item),
        ],
      ),
    );
  }

  /// File name for an export made at [now].
  static String fileName(DateTime now) {
    final local = now.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return 'alloy-profile-${local.year}-$month-$day.json';
  }

  /// JSON tree of [profile].
  static Map<String, Object?> toJson(UserProfile profile) {
    return {
      'format': formatTag,
      'version': profile.version,
      'exportedAt': profile.exportedAt.toUtc().toIso8601String(),
      'settings': _settingsToJson(profile.settings),
      'playlists': [
        for (final playlist in profile.playlists)
          {
            'name': playlist.name,
            'tracks': [
              for (final track in playlist.tracks) _trackRefToJson(track),
            ],
          },
      ],
      'favorites': [
        for (final track in profile.favorites) _trackRefToJson(track),
      ],
      'statistics': {
        'tracks': [
          for (final track in profile.statistics.tracks) _trackRefToJson(track),
        ],
        'plays': [
          for (final play in profile.statistics.plays)
            {
              'trackId': play.trackId,
              'playedAt': play.playedAt.toUtc().toIso8601String(),
            },
        ],
      },
      'lyrics': [
        for (final lyrics in profile.lyrics)
          {
            'track': _trackRefToJson(lyrics.track),
            'text': lyrics.text,
            'translations': [
              for (final translation in lyrics.translations)
                {
                  'language': translation.language,
                  'hash': translation.lyricsHash,
                  'lines': translation.lines,
                },
            ],
          },
      ],
    };
  }

  static Map<String, Object?> _trackRefToJson(ProfileTrackRef track) {
    return {
      'id': track.id,
      'title': track.title,
      'artist': ?track.artist,
      'album': ?track.album,
      'durationMs': ?track.durationMs,
    };
  }

  static Map<String, Object?> _settingsToJson(AppSettings settings) {
    return {
      'accentArgb': ?settings.accentArgb,
      'accentSource': settings.accentSource.name,
      'appIconId': settings.appIconId,
      'iconPack': settings.iconPack.name,
      'searchInBarEnabled': settings.searchInBarEnabled,
      'activeTabPillStyle': settings.activeTabPillStyle.name,
      'navOrder': [for (final tab in settings.navOrder) tab.name],
      'startTab': settings.startTab.name,
      'libraryStartTab': settings.libraryStartTab.name,
      'libraryTracksSort': settings.libraryTracksSort.name,
      'libraryShowDuration': settings.libraryShowDuration,
      'libraryPlaylistsSort': settings.libraryPlaylistsSort.name,
      'libraryArtistsSort': settings.libraryArtistsSort.name,
      'libraryAlbumsSort': settings.libraryAlbumsSort.name,
      'libraryAlbumsView': settings.libraryAlbumsView.name,
      'libraryAlbumsColumns': settings.libraryAlbumsColumns.name,
      'libraryArtistsView': settings.libraryArtistsView.name,
      'libraryArtistsGroupBy': settings.libraryArtistsGroupBy.name,
      'libraryHideUnknownArtists': settings.libraryHideUnknownArtists,
      'librarySplitCollaborations': settings.librarySplitCollaborations,
      'libraryTabOrder': [for (final tab in settings.libraryTabOrder) tab.name],
      'hiddenLibraryTabs': [
        for (final tab in settings.hiddenLibraryTabs) tab.name,
      ],
      'libraryTabSize': settings.libraryTabSize.name,
      'localeCode': ?settings.localeCode,
      'discoverPlayOnOpening': settings.discoverPlayOnOpening,
      'discoverBackToMusicOnLeaving': settings.discoverBackToMusicOnLeaving,
      'equalizerEnabled': settings.equalizerEnabled,
      'equalizerPreset': settings.equalizerPreset.name,
      'equalizerGainsDb': settings.equalizerGainsDb,
      'playbackSpeed': settings.playbackSpeed,
      'pitch': settings.pitch,
      'autoTranslateLyrics': settings.autoTranslateLyrics,
      'translationLanguage': settings.translationLanguage,
      'onboardingCompleted': settings.onboardingCompleted,
      'excludedFolders': settings.excludedFolders,
      'homeGradientFromCover': settings.homeGradientFromCover,
    };
  }

  static AppSettings _settingsFromJson(Map<String, Object?> map) {
    const defaults = AppSettings();

    return AppSettings(
      accentArgb: _asInt(map['accentArgb']) ?? defaults.accentArgb,
      accentSource:
          _enumByName(map['accentSource'], AccentSource.values) ??
          defaults.accentSource,
      appIconId: _asText(map['appIconId']) ?? defaults.appIconId,
      iconPack:
          _enumByName(map['iconPack'], AppIconPack.values) ?? defaults.iconPack,
      searchInBarEnabled:
          _asBool(map['searchInBarEnabled']) ?? defaults.searchInBarEnabled,
      activeTabPillStyle:
          _enumByName(map['activeTabPillStyle'], AppTabPillStyle.values) ??
          defaults.activeTabPillStyle,
      navOrder:
          _navOrder(map['navOrder']) ??
          defaults.navOrder.where(isAppTabEnabled).toList(),
      startTab:
          _enabledTab(_enumByName(map['startTab'], AppTab.values)) ??
          defaults.startTab,
      libraryStartTab:
          _enumByName(map['libraryStartTab'], LibraryStartTab.values) ??
          defaults.libraryStartTab,
      libraryTracksSort:
          _enumByName(map['libraryTracksSort'], TrackSort.values) ??
          defaults.libraryTracksSort,
      libraryShowDuration:
          _asBool(map['libraryShowDuration']) ?? defaults.libraryShowDuration,
      libraryPlaylistsSort:
          _enumByName(map['libraryPlaylistsSort'], PlaylistSort.values) ??
          defaults.libraryPlaylistsSort,
      libraryArtistsSort:
          _enumByName(map['libraryArtistsSort'], ArtistSort.values) ??
          defaults.libraryArtistsSort,
      libraryAlbumsSort:
          _enumByName(map['libraryAlbumsSort'], AlbumSort.values) ??
          defaults.libraryAlbumsSort,
      libraryAlbumsView:
          _enumByName(map['libraryAlbumsView'], AlbumView.values) ??
          defaults.libraryAlbumsView,
      libraryAlbumsColumns:
          _enumByName(map['libraryAlbumsColumns'], AlbumColumns.values) ??
          defaults.libraryAlbumsColumns,
      libraryArtistsView:
          _enumByName(map['libraryArtistsView'], ArtistView.values) ??
          defaults.libraryArtistsView,
      libraryArtistsGroupBy:
          _enumByName(map['libraryArtistsGroupBy'], ArtistGroupBy.values) ??
          defaults.libraryArtistsGroupBy,
      libraryHideUnknownArtists:
          _asBool(map['libraryHideUnknownArtists']) ??
          defaults.libraryHideUnknownArtists,
      librarySplitCollaborations:
          _asBool(map['librarySplitCollaborations']) ??
          defaults.librarySplitCollaborations,
      libraryTabOrder:
          _libraryTabOrder(map['libraryTabOrder']) ?? defaults.libraryTabOrder,
      hiddenLibraryTabs:
          _hiddenLibraryTabs(map['hiddenLibraryTabs']) ??
          defaults.hiddenLibraryTabs,
      libraryTabSize:
          _enumByName(map['libraryTabSize'], LibraryTabSize.values) ??
          defaults.libraryTabSize,
      localeCode: _asText(map['localeCode']) ?? defaults.localeCode,
      discoverPlayOnOpening:
          _asBool(map['discoverPlayOnOpening']) ??
          defaults.discoverPlayOnOpening,
      discoverBackToMusicOnLeaving:
          _asBool(map['discoverBackToMusicOnLeaving']) ??
          defaults.discoverBackToMusicOnLeaving,
      equalizerEnabled:
          _asBool(map['equalizerEnabled']) ?? defaults.equalizerEnabled,
      equalizerPreset:
          _enumByName(map['equalizerPreset'], EqualizerPreset.values) ??
          defaults.equalizerPreset,
      equalizerGainsDb:
          _gains(map['equalizerGainsDb']) ?? defaults.equalizerGainsDb,
      playbackSpeed: _rate(map['playbackSpeed']) ?? defaults.playbackSpeed,
      pitch: _rate(map['pitch']) ?? defaults.pitch,
      autoTranslateLyrics:
          _asBool(map['autoTranslateLyrics']) ?? defaults.autoTranslateLyrics,
      translationLanguage:
          _asText(map['translationLanguage']) ?? defaults.translationLanguage,
      onboardingCompleted:
          _asBool(map['onboardingCompleted']) ?? defaults.onboardingCompleted,
      excludedFolders:
          _folders(map['excludedFolders']) ?? defaults.excludedFolders,
      homeGradientFromCover:
          _asBool(map['homeGradientFromCover']) ??
          defaults.homeGradientFromCover,
    );
  }

  static ProfilePlaylist? _playlistFromJson(Object? value) {
    final map = _asMap(value);
    if (map == null) return null;
    final name = _asText(map['name']);
    if (name == null) return null;
    return ProfilePlaylist(
      name: name,
      tracks: [
        for (final item in _asList(map['tracks']) ?? const [])
          ?_trackRefFromJson(item),
      ],
    );
  }

  static ProfileTrackRef? _trackRefFromJson(Object? value) {
    final map = _asMap(value);
    if (map == null) return null;
    final id = _asText(map['id']);
    final title = _asText(map['title']);
    if (id == null || title == null) return null;
    final durationMs = _asInt(map['durationMs']);
    return ProfileTrackRef(
      id: id,
      title: title,
      artist: _asText(map['artist']),
      album: _asText(map['album']),
      durationMs: durationMs != null && durationMs > 0 ? durationMs : null,
    );
  }

  static ProfilePlay? _playFromJson(Object? value) {
    final map = _asMap(value);
    if (map == null) return null;
    final trackId = _asText(map['trackId']);
    final playedAt = DateTime.tryParse(_asText(map['playedAt']) ?? '');
    if (trackId == null || playedAt == null) return null;
    return ProfilePlay(trackId: trackId, playedAt: playedAt);
  }

  static ProfileLyrics? _lyricsFromJson(Object? value) {
    final map = _asMap(value);
    if (map == null) return null;
    final track = _trackRefFromJson(map['track']);
    // The text keeps its line breaks; a blank entry carries nothing.
    final text = _asText(map['text']);
    if (track == null || text == null) return null;
    return ProfileLyrics(
      track: track,
      text: text,
      translations: [
        for (final item in _asList(map['translations']) ?? const [])
          ?_translationFromJson(item),
      ],
    );
  }

  static ProfileLyricsTranslation? _translationFromJson(Object? value) {
    final map = _asMap(value);
    if (map == null) return null;
    final language = _asText(map['language']);
    final hash = _asText(map['hash']);
    final lines = _lines(map['lines']);
    if (language == null || hash == null || lines == null || lines.isEmpty) {
      return null;
    }
    return ProfileLyricsTranslation(
      language: language,
      lyricsHash: hash,
      lines: lines,
    );
  }

  /// Decodes one entry per source line; a non-string entry becomes null.
  static List<String?>? _lines(Object? value) {
    final list = _asList(value);
    if (list == null) return null;
    final lines = <String?>[];
    for (final item in list) {
      lines.add(item is String ? item : null);
    }
    return lines;
  }

  static List<AppTab>? _navOrder(Object? value) {
    final list = _asList(value);
    if (list == null) return null;
    final ordered = <AppTab>[];
    for (final item in list) {
      final tab = _enumByName(_asText(item), AppTab.values);
      if (tab != null && isAppTabEnabled(tab) && !ordered.contains(tab)) {
        ordered.add(tab);
      }
    }
    // A profile that lost tabs keeps every destination this build can show.
    for (final tab in enabledAppTabs) {
      if (!ordered.contains(tab)) ordered.add(tab);
    }
    return ordered;
  }

  static List<LibraryStartTab>? _libraryTabOrder(Object? value) {
    final list = _asList(value);
    if (list == null) return null;
    final ordered = <LibraryStartTab>[];
    for (final item in list) {
      final tab = _enumByName(_asText(item), LibraryStartTab.values);
      if (tab != null && !ordered.contains(tab)) ordered.add(tab);
    }
    // A profile that lost tabs keeps every library section this build shows.
    for (final tab in LibraryStartTab.values) {
      if (!ordered.contains(tab)) ordered.add(tab);
    }
    return ordered;
  }

  static List<LibraryStartTab>? _hiddenLibraryTabs(Object? value) {
    final list = _asList(value);
    if (list == null) return null;
    final hidden = <LibraryStartTab>[];
    for (final item in list) {
      final tab = _enumByName(_asText(item), LibraryStartTab.values);
      if (tab != null && !hidden.contains(tab)) hidden.add(tab);
    }
    return hidden;
  }

  /// Drops destinations this build does not show.
  static AppTab? _enabledTab(AppTab? tab) {
    return tab != null && isAppTabEnabled(tab) ? tab : null;
  }

  /// Decodes the equalizer curve; a malformed or incomplete one is dropped.
  static List<double>? _gains(Object? value) {
    final list = _asList(value);
    if (list == null) return null;
    final gains = <double>[];
    for (final item in list) {
      final gain = _asDouble(item);
      if (gain == null) return null;
      gains.add(EqualizerBands.clampGain(gain));
    }
    return EqualizerBands.fits(gains) ? gains : null;
  }

  /// Decodes a speed or pitch factor, clamped into the supported range.
  static double? _rate(Object? value) {
    final rate = _asDouble(value);
    return rate == null ? null : PlaybackRate.clamp(rate);
  }

  /// Decodes folders, dropping blank and repeated entries.
  static List<String>? _folders(Object? value) {
    final list = _asList(value);
    if (list == null) return null;
    final folders = <String>[];
    for (final item in list) {
      final folder = _asText(item);
      if (folder != null && !folders.contains(folder)) folders.add(folder);
    }
    return folders;
  }

  static T? _enumByName<T extends Enum>(Object? value, List<T> values) {
    final name = _asText(value);
    if (name == null) return null;
    for (final candidate in values) {
      if (candidate.name == name) return candidate;
    }
    return null;
  }

  static Map<String, Object?>? _asMap(Object? value) {
    if (value is! Map) return null;
    return {
      for (final entry in value.entries)
        if (entry.key is String) entry.key as String: entry.value,
    };
  }

  static List<Object?>? _asList(Object? value) {
    return value is List ? value : null;
  }

  static String? _asText(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    return null;
  }

  static bool? _asBool(Object? value) => value is bool ? value : null;
}
