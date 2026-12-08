import 'dart:typed_data';

import 'package:alloy/core/result.dart';
import 'package:alloy/features/library/domain/lyrics_provider.dart';
import 'package:alloy/features/library/domain/track.dart';
import 'package:alloy/features/share/domain/share_card_labels.dart';
import 'package:alloy/features/share/domain/share_card_preview.dart';
import 'package:alloy/features/share/domain/share_config.dart';
import 'package:alloy/features/share/domain/share_file_saver.dart';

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

  /// Draws the card and cuts the audio segment of [track] for [config].
  ///
  /// [labels] are the localized strings drawn on the card and [lines] the
  /// lyric lines it shows. [activeLine] keeps the lyrics window on the line
  /// that is sounding when the listener shares. A missing audio segment does
  /// not fail the preparation: [ShareArtifacts.hasAudio] stays false and the
  /// listener is told when the audio was expected.
  Future<Result<ShareArtifacts>> prepare({
    required Track track,
    required ShareConfig config,
    ShareCardLabels labels = const ShareCardLabels(),
    List<LyricLine> lines = const <LyricLine>[],
    int? activeLine,
  });

  /// Opens the platform share sheet with the image and its audio.
  Future<Result<void>> share(ShareArtifacts artifacts, {String? text});

  /// Opens the platform share sheet with only the audio segment.
  Future<Result<void>> shareAudio(ShareArtifacts artifacts, {String? text});

  /// Saves the card and, when it travels, the audio segment.
  ///
  /// Returns where each file landed, so the screen can tell the listener.
  Future<Result<ShareSavedFiles>> save(ShareArtifacts artifacts);
}
