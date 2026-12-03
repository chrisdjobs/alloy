import 'package:alloy/features/library/domain/device_scan_exclusions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps music outside the known folders', () {
    expect(
      isExcludedMusicPath('/storage/emulated/0/Music/Artist/song.mp3'),
      isFalse,
    );
  });

  test('skips WhatsApp audio and voice notes', () {
    expect(
      isExcludedMusicPath(
        '/storage/emulated/0/WhatsApp/Media/WhatsApp Audio/voice.opus',
      ),
      isTrue,
    );
    expect(
      isExcludedMusicPath(
        '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/'
        'Media/WhatsApp Voice Notes/note.opus',
      ),
      isTrue,
    );
  });

  test('skips sounds that are not music', () {
    for (final folder in [
      'Notifications',
      'Alarms',
      'Ringtones',
      'Podcasts',
      'Audiobooks',
      'Download',
      'Downloads',
    ]) {
      expect(
        isExcludedMusicPath('/storage/emulated/0/$folder/sound.mp3'),
        isTrue,
        reason: folder,
      );
    }
  });

  test('matches default names as whole segments, not substrings', () {
    expect(
      isExcludedMusicPath('/storage/emulated/0/MyDownloadsMusic/song.mp3'),
      isFalse,
    );
  });

  test('matches the default names regardless of case', () {
    expect(
      isExcludedMusicPath('/storage/emulated/0/whatsapp/Media/audio.mp3'),
      isTrue,
    );
  });

  test('skips custom folders by name or path fragment', () {
    const path = '/storage/emulated/0/Voice Recorder/note.m4a';

    expect(isExcludedMusicPath(path, extraFolders: ['voice recorder']), isTrue);
    expect(isExcludedMusicPath(path, extraFolders: ['Voice Rec']), isTrue);
    expect(isExcludedMusicPath(path, extraFolders: ['Music']), isFalse);
  });

  test('ignores blank custom folders', () {
    expect(
      isExcludedMusicPath(
        '/storage/emulated/0/Music/song.mp3',
        extraFolders: ['  '],
      ),
      isFalse,
    );
  });
}
