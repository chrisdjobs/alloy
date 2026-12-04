/// Template a share card is built from.
enum ShareCard {
  /// Cover, title and artist only.
  cover,

  /// The chosen lyric lines, with a small cover, title and artist.
  lyrics,

  /// Cover, title, artist, album and the listening metadata of the file.
  listening,
}
