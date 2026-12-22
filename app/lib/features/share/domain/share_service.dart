import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/share/domain/share_artifacts.dart';
import 'package:alloy/features/share/domain/share_card_labels.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';
import 'package:alloy/features/share/domain/share_config.dart';
import 'package:alloy/features/share/domain/share_file_saver.dart';

export 'package:alloy/features/share/domain/share_artifacts.dart';

/// Builds and sends the share of one track.
abstract interface class ShareService {
  /// Whether the platform can open a share sheet with files.
  ///
  /// Desktop Linux only saves the card; the share action is hidden there.
  bool get canShare;

  /// Whether [track] can provide an audio segment to share.
  ///
  /// False for tracks without a local audio file or a known duration, so the
  /// screen can disable the audio switch instead of promising an attachment
  /// that `prepare` will drop.
  Future<bool> canExtractAudio(Track track);

  /// Draws the frame of the on-screen preview at [width].
  ///
  /// The height follows the aspect ratio of [ShareConfig.format]. The
  /// background is the card without lyrics; the screen draws the lines as live
  /// text, so the highlight can follow the clip without rasterizing the card
  /// again. No audio is cut here; [prepare] does that for the final share.
  Future<Result<ShareCardPreview>> renderCard({
    required Track track,
    required ShareConfig config,
    required int width,
    ShareCardLabels labels = const ShareCardLabels(),
    List<LyricLine> lines = const <LyricLine>[],
  });

  /// Builds the card and cuts the audio segment of [track] for [config].
  ///
  /// [labels] are the localized strings drawn on the card and [lines] the
  /// lyric lines it shows. On Android the result is one MP4: the lyrics card
  /// moves its active line with the segment and the other templates repeat a
  /// still frame. Elsewhere it keeps the PNG and the audio apart, and
  /// [activeLine] marks the line that is sounding when the listener shares.
  /// A missing audio segment does not fail the preparation:
  /// [ShareArtifacts.hasAudio] stays false and the listener is told when the
  /// audio was expected.
  Future<Result<ShareArtifacts>> prepare({
    required Track track,
    required ShareConfig config,
    ShareCardLabels labels = const ShareCardLabels(),
    List<LyricLine> lines = const <LyricLine>[],
    int? activeLine,
  });

  /// Opens the platform share sheet with the prepared files.
  ///
  /// A video travels as a single `video/mp4` attachment; the fallback shares
  /// the PNG and its audio.
  Future<Result<void>> share(ShareArtifacts artifacts, {String? text});

  /// Saves the prepared files where the listener can find them.
  ///
  /// Returns where each file landed, so the screen can tell the listener.
  Future<Result<ShareSavedFiles>> save(ShareArtifacts artifacts);
}
