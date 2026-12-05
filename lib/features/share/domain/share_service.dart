import 'dart:typed_data';

import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/share/domain/share_card_labels.dart';
import 'package:alloy/features/share/domain/share_config.dart';

/// Image and optional audio built for one share action.
final class ShareArtifacts {
  /// Creates the artifacts.
  const new({
    required this.imageBytes,
    required this.imageName,
    this.audioBytes,
    this.audioName,
  });

  /// Encoded PNG of the card.
  final Uint8List imageBytes;

  /// File name of [imageBytes].
  final String imageName;

  /// Encoded audio segment, when the configuration asked for one.
  final Uint8List? audioBytes;

  /// File name of [audioBytes].
  final String? audioName;

  /// Whether an audio segment was built.
  bool get hasAudio => audioBytes != null && audioName != null;
}

/// Builds and sends the share of one track.
abstract interface class ShareService {
  /// Whether the platform can open a share sheet with files.
  ///
  /// Desktop Linux only saves the card; the share action is hidden there.
  bool get canShare;

  /// Whether [track] can provide an audio segment to share.
  ///
  /// False for tracks without a local MP3 or a known duration, so the screen
  /// can disable the audio switch instead of promising an attachment that
  /// `prepare` will drop.
  Future<bool> canExtractAudio(Track track);

  /// Draws only the card at [width], for the on-screen preview.
  ///
  /// The height follows the aspect ratio of [ShareConfig.format]. No audio is
  /// cut here; [prepare] does that for the final share. [activeLine] marks the
  /// lyric line playing in the preview; exported cards leave it null.
  Future<Result<Uint8List>> renderCard({
    required Track track,
    required ShareConfig config,
    required int width,
    ShareCardLabels labels = const ShareCardLabels(),
    List<LyricLine> lines = const <LyricLine>[],
    int? activeLine,
  });

  /// Draws the card and cuts the audio segment of [track] for [config].
  ///
  /// [labels] are the localized strings drawn on the card and [lines] the
  /// lyric lines it shows. A missing audio segment does not fail the
  /// preparation: [ShareArtifacts.hasAudio] stays false and the listener is
  /// told when the audio was expected.
  Future<Result<ShareArtifacts>> prepare({
    required Track track,
    required ShareConfig config,
    ShareCardLabels labels = const ShareCardLabels(),
    List<LyricLine> lines = const <LyricLine>[],
  });

  /// Opens the platform share sheet with the image and its audio.
  Future<Result<void>> share(ShareArtifacts artifacts, {String? text});

  /// Opens the platform share sheet with only the audio segment.
  Future<Result<void>> shareAudio(ShareArtifacts artifacts, {String? text});

  /// Saves the image where the listener can find it.
  Future<Result<String>> saveImage(ShareArtifacts artifacts);
}
