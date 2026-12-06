import 'package:alloy/shared/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Type scale for the Alloy visual identity.
///
/// Space Grotesk carries titles, Inter everything else. Every weight maps to a
/// bundled static file: Space Grotesk 500/700, Inter 400/500/600.
abstract final class AppTextStyles {
  /// Large display text.
  static const TextStyle display = TextStyle(
    fontFamily: AppFonts.spaceGrotesk,
    fontSize: 40,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
  );

  /// Screen headline.
  static const TextStyle headline = TextStyle(
    fontFamily: AppFonts.spaceGrotesk,
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  /// Section title.
  static const TextStyle title = TextStyle(
    fontFamily: AppFonts.spaceGrotesk,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  /// Headline figure of a statistics tile, such as "448".
  ///
  /// Smaller than [title] so the card stays compact, like the visual
  /// references. Tabular figures keep the digits from shifting width while
  /// the counter animates.
  static const TextStyle statValue = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Body copy.
  static const TextStyle body = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );

  /// Lyrics text on the now-playing screen.
  ///
  /// Space Grotesk keeps the lyrics in the same family as the player titles;
  /// the size leaves room for the cover-sized lyrics box.
  static const TextStyle lyrics = TextStyle(
    fontFamily: AppFonts.spaceGrotesk,
    fontSize: 20,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
  );

  /// Title of a track in a list row.
  static const TextStyle trackTitle = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  /// Track title on the now-playing screen.
  static const TextStyle playerTitle = TextStyle(
    fontFamily: AppFonts.spaceGrotesk,
    fontSize: 24,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  /// Album name in the now-playing header.
  static const TextStyle playerHeader = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  /// Times and technical line under the now-playing seek bar.
  ///
  /// Tabular figures keep the digits from shifting as the position advances.
  static const TextStyle playerMeta = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Artist line under a track title.
  static const TextStyle trackArtist = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
  );

  /// Uppercase labels and captions.
  static const TextStyle label = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 11,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.4,
  );

  /// Uppercase section header, such as "Recently added".
  static const TextStyle sectionHeader = TextStyle(
    fontFamily: AppFonts.spaceGrotesk,
    fontSize: 16,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 1,
  );

  /// Prominent uppercase action label, such as the shuffle row.
  ///
  /// Inter ships up to w600, the closest weight to the previous w700.
  static const TextStyle action = TextStyle(
    fontFamily: AppFonts.inter,
    fontSize: 14,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
  );
}
