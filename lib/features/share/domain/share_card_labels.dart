/// Text a share card draws, already localized by the caller.
///
/// The renderer has no `BuildContext`, so every string it paints arrives here
/// instead of coming from the l10n bundle.
final class ShareCardLabels {
  /// Creates the labels of one card.
  const new({this.listening, this.tagline, this.quality});

  /// Eyebrow of the listening template, such as "Your listening".
  final String? listening;

  /// Small line under the artist, such as "Just found it".
  final String? tagline;

  /// Technical line of the file, such as `44.1 kHz · 320 kbps · MP3`.
  final String? quality;
}
