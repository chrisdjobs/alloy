/// Folders a device scan never reads, matched as whole path segments.
///
/// The names match the folders Android itself uses for sounds that are not
/// music, plus WhatsApp, where voice notes and shared audio live.
const defaultExcludedFolderNames = <String>[
  'WhatsApp',
  'Notifications',
  'Alarms',
  'Ringtones',
  'Podcasts',
  'Audiobooks',
  'Download',
  'Downloads',
  'Voice Recordings',
  'Recordings',
];

/// Lowercase names checked against every segment of a file path.
final Set<String> _defaultSegments = {
  for (final name in defaultExcludedFolderNames) name.toLowerCase(),
};

/// Splits a path into its segments, whichever separator the platform uses.
final _separators = RegExp(r'[\\/]+');

/// Whether [path] lives in a folder a device scan must skip.
///
/// The default exclusions match a whole path segment, so a folder called
/// "Downloads" is skipped without touching "MyDownloadsMusic". [extraFolders]
/// come from the listener and match anywhere in the path, so a typed folder
/// name or a fragment of it both work.
bool isExcludedMusicPath(
  String path, {
  Iterable<String> extraFolders = const [],
}) {
  final lower = path.toLowerCase();
  if (lower.split(_separators).any(_defaultSegments.contains)) return true;

  for (final folder in extraFolders) {
    final needle = folder.trim().toLowerCase();
    if (needle.isNotEmpty && lower.contains(needle)) return true;
  }
  return false;
}
