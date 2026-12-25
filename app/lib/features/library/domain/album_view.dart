/// How the albums section lays out its covers.
enum AlbumView {
  /// Circular covers.
  circles,

  /// Rounded-square covers.
  rounded,

  /// One row per album.
  list,
}

/// Number of columns of the albums grid.
enum AlbumColumns {
  /// Two covers per row.
  two,

  /// Three covers per row.
  three,

  /// Four covers per row.
  four;

  /// Columns per row as an integer.
  int get count => switch (this) {
    AlbumColumns.two => 2,
    AlbumColumns.three => 3,
    AlbumColumns.four => 4,
  };
}
