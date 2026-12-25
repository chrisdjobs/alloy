/// How the artists section lays out its covers.
enum ArtistView {
  /// Cards with a square cover and the artist's stats.
  grid,

  /// Circular covers.
  circles,

  /// One row per artist.
  list,
}

/// Source of the artist name tracks are grouped by.
enum ArtistGroupBy {
  /// Song artist tag, falling back to the file's artist.
  songArtist,

  /// Album artist tag, falling back to the song artist when missing.
  albumArtist,
}
