/// Container and MIME type of the audio segment a share carries.
///
/// MP3 sources travel as an MP3 cut, with no re-encode. Every other local
/// format is re-encoded to AAC in M4A, the portable audio encoder Android
/// guarantees through MediaCodec.
enum ShareAudioFormat {
  /// MPEG audio layer III, cut from an MP3 source.
  mp3('mp3', 'audio/mpeg'),

  /// AAC audio in an MP4 container, re-encoded from another source format.
  m4a('m4a', 'audio/mp4');

  /// Creates the format entry.
  new(this.extension, this.mimeType);

  /// File extension, without the dot.
  final String extension;

  /// MIME type reported to the share sheet and the saver.
  final String mimeType;
}
