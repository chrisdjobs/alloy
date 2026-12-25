import 'package:material_ui/material_ui.dart';

/// Font families bundled in `assets/fonts/`.
///
/// Single source of truth for family names: `AppTextStyles` references these
/// constants and no other code writes a family string.
abstract final class AppFonts {
  /// Page titles, section headers and the now-playing track title.
  static const String spaceGrotesk = 'SpaceGrotesk';

  /// Body, subtitles, labels, buttons and captions.
  static const String inter = 'Inter';
}

/// Core palette for the single Alloy visual identity.
abstract final class AppColors {
  /// Near-black page background.
  static const Color background = Color(0xFF0D0D0D);

  /// Raised card and panel surface.
  static const Color surface = Color(0xFF1A1A1A);

  /// Higher surface for overlays and menus.
  static const Color surfaceHigh = Color(0xFF242424);

  /// Default accent; user-changeable later.
  static const Color accent = Color(0xFFFFB300);

  /// Text and icons drawn on top of the accent.
  static const Color onAccent = Color(0xFF0D0D0D);

  /// Primary text.
  static const Color textPrimary = Color(0xFFF4F1EA);

  /// Secondary text.
  static const Color textSecondary = Color(0xFFA8A29A);

  /// Supporting text under primary content, such as a lyrics translation.
  static const Color textSubtle = Color(0xFF928C82);

  /// Placeholder and disabled text.
  static const Color textMuted = Color(0xFF6E6A63);

  /// Borders and dividers.
  static const Color outline = Color(0xFF2E2E2E);

  /// Errors and destructive actions.
  static const Color error = Color(0xFFFF6B6B);

  /// Black scrim over a blurred cover.
  ///
  /// Darkening the backdrop only improves text contrast, so secondary text
  /// stays readable on bright covers.
  static const Color backdropScrim = Color(0x73000000);

  /// Same tone as [surface] with no opacity, used by the fade of a scroll hint.
  static const Color surfaceTransparent = Color(0x001A1A1A);

  /// Minimum contrast ratio for text drawn over a cover-derived background.
  ///
  /// Not a color, but it belongs with the palette: Phase 6 derives gradients
  /// from artwork and must keep text readable (WCAG AA for normal text).
  static const double minCoverTextContrast = 4.5;

  /// Opacity of the accent tint behind an item marked in the selection mode.
  ///
  /// The accent is user-changeable, so the tint is derived from the theme's
  /// primary color instead of being a fixed value.
  static const double selectionTint = 0.16;
}

/// Spacing scale in logical pixels.
abstract final class AppSpacing {
  /// 4 px.
  static const double xs = 4;

  /// 8 px.
  static const double sm = 8;

  /// 12 px.
  static const double md = 12;

  /// 16 px.
  static const double lg = 16;

  /// 24 px.
  static const double xl = 24;

  /// 32 px.
  static const double xxl = 32;

  /// Horizontal gutter of a page's content.
  static const double page = 20;
}

/// Corner radii in logical pixels.
abstract final class AppRadii {
  /// Small radius, 12 px.
  static const double sm = 12;

  /// Medium radius, 16 px.
  static const double md = 16;

  /// Large radius, 24 px.
  static const double lg = 24;

  /// Rounded-square artwork tiles (library rows, mini-player, now-playing).
  static const double artworkTile = 12;

  /// Rounded rectangle used by cards.
  static const BorderRadius card = BorderRadius.all(Radius.circular(md));

  /// Larger corner radius for floating cards, such as the mini-player.
  static const BorderRadius cardLarge = BorderRadius.all(Radius.circular(lg));

  /// Rounded rectangle used by artwork tiles.
  static const BorderRadius artwork = BorderRadius.all(
    Radius.circular(artworkTile),
  );

  /// Large artwork used by the now-playing screen.
  static const BorderRadius artworkLarge = BorderRadius.all(
    Radius.circular(md),
  );

  /// Active pill of the bottom bar: a rounded square, not a capsule.
  static const BorderRadius navPill = BorderRadius.all(Radius.circular(sm));

  /// Fully rounded pill.
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));

  /// Caps of the bars of the playing indicator.
  static const BorderRadius playingBar = BorderRadius.all(Radius.circular(2));

  /// Caps of the bars of the Home activity chart.
  static const BorderRadius activityBar = BorderRadius.all(Radius.circular(2));

  /// Tiles inside a cover collage.
  static const BorderRadius collageTile = BorderRadius.all(Radius.circular(2));
}

/// Fixed sizes shared by the player and library surfaces.
abstract final class AppSizing {
  /// Cover thumbnail in a library row.
  static const double coverRow = 48;

  /// Height of a library row, cover included.
  static const double trackRow = 60;

  /// Text block under an album or artist cover: title and one caption line.
  static const double libraryTileText = 60;

  /// Height of a three-column artist card's text block and inner padding,
  /// cover excluded.
  static const double artistCardText = 65;

  /// Padding inside a three-column artist card around its square cover.
  static const double artistCardPadding = 4;

  /// Width of the underline under the active library tab.
  static const double tabUnderlineWidth = 38;

  /// Thickness of the underline under the active library tab.
  static const double tabUnderlineHeight = 2;

  /// Cover thumbnail in the mini-player.
  static const double coverMiniPlayer = 44;

  /// Maximum width of the now-playing content on wide layouts.
  static const double nowPlayingMaxWidth = 520;

  /// Diameter of the round play/pause button.
  static const double nowPlayingPlayButton = 64;

  /// Width of a square icon button in a header row.
  static const double iconButton = 48;

  /// Thickness of the accent seek bar.
  static const double waveformHeight = 40;

  /// Width of one bar of the waveform seek bar.
  static const double waveformBarWidth = 2;

  /// Gap between two bars of the waveform seek bar.
  static const double waveformBarGap = 2;

  /// Thickness of the plain progress line shown while a track has no waveform.
  static const double seekBarLineHeight = 4;

  /// Height of the compact bottom bar.
  static const double navBarHeight = 68;

  /// Width of the active pill in the compact bottom bar.
  static const double navPillWidth = 56;

  /// Height of the active pill in the compact bottom bar.
  static const double navPillHeight = 32;

  /// Height of an equalizer band slider.
  static const double equalizerBandSlider = 168;

  /// Icon size inside the bottom bar.
  static const double navIcon = 20;

  /// Height of a quick-access card on the Home screen.
  static const double quickAccessHeight = 100;

  /// Height of the Home activity chart's plot area.
  static const double activityChartHeight = 96;

  /// Gap between two bars of the Home activity chart.
  static const double activityBarGap = 2;

  /// Height of the segmented lyrics bar of the statistics card.
  static const double lyricsBarHeight = 8;

  /// Diameter of a legend dot of the lyrics breakdown.
  static const double lyricsDot = 10;

  /// Shortest bar of the Home activity chart, used for days without plays.
  static const double activityBarMinHeight = 2;

  /// Cover size of the Home carousels.
  static const double homeCarouselCover = 120;

  /// Height of a Home carousel, cover plus its two text lines.
  static const double homeCarouselHeight = 176;

  /// Height of the Home mix carousel, cover plus a two-line description.
  static const double homeMixCarouselHeight = 192;

  /// Gap between the tiles of a cover collage.
  static const double collageGap = 2;

  /// Maximum size of the discovery card.
  static const double discoverCardMax = 420;

  /// Diameter of the round play button of the discovery deck.
  static const double discoverPlayButton = 64;

  /// Diameter of the secondary discovery actions.
  static const double discoverActionButton = 52;

  /// Width of the grab handle at the top of a bottom sheet.
  static const double sheetHandleWidth = 40;

  /// Height of the grab handle at the top of a bottom sheet.
  static const double sheetHandleHeight = 4;

  /// Share of the screen height the track options menu may cover.
  ///
  /// Taller menus scroll instead of running past the edge of the screen.
  static const double trackMenuMaxHeightFactor = 0.6;

  /// Widest the track options menu may get.
  ///
  /// Narrow enough to read as a context menu on top of the list, and wide
  /// enough for the longest action label at the body size.
  static const double trackMenuMaxWidth = 260;

  /// Widest the now-playing options menu may get.
  ///
  /// Wider than the Material default for the longest labels, but narrower than
  /// the track options menu: it is a secondary menu over the player, not the
  /// track's full action list.
  static const double nowPlayingMenuMaxWidth = 220;

  /// Height of a divider between two groups of the track options menu.
  static const double trackMenuDividerHeight = 8;

  /// Height of the chevron hint at the end of the track options menu.
  static const double trackMenuHintHeight = 28;

  /// Icon size of one action in the track options menu.
  static const double trackMenuIcon = 18;

  /// Width of the label column of the track details sheet.
  static const double trackDetailsLabelWidth = 96;

  /// Cover shown in the cover row of the track editor.
  static const double trackEditCover = 80;

  /// Height of the save button of the track editor.
  static const double trackEditSave = 48;

  /// Icon size inside a filter chip.
  static const double chipIcon = 16;

  /// Shortest bar of the playing indicator drawn over a library cover.
  static const double playingBarMinHeight = 6;

  /// Tallest bar of the playing indicator drawn over a library cover.
  static const double playingBarMaxHeight = 18;

  /// Width of one bar of the playing indicator.
  static const double playingBarWidth = 3;

  /// Space on each side of a playing-indicator bar.
  static const double playingBarGap = 2;

  /// Diameter of an accent swatch in the appearance settings.
  static const double accentSwatch = 36;

  /// Box of an accent swatch, selected ring included.
  static const double accentSwatchBox = 44;

  /// Thickness of the ring around the selected accent swatch.
  static const double accentSwatchRing = 2;

  /// Width and height of one app icon in the general settings.
  static const double appIconTile = 96;

  /// Thickness of the ring around the selected app icon.
  static const double appIconRing = 2;

  /// Diameter of the identity avatar on the Me screen.
  static const double profileAvatar = 68;

  /// Height of the Home glow box. It is taller than the header content so the
  /// vertical fade of `PresetGlow` has room to reach zero.
  static const double homeGlowHeight = 320;

  /// Icon size of a row in the settings screens.
  static const double settingsRowIcon = 24;

  /// Height of the bar preview in the widget appearance settings.
  static const double widgetPreviewBar = 80;

  /// Side of the square preview in the widget appearance settings.
  static const double widgetPreviewSquare = 150;

  /// Width of the cover strip of a cover-at-the-edge widget preview.
  static const double widgetPreviewEdgeCover = 64;

  /// Width of the cover strip in the narrow square preview; the 64 dp strip
  /// leaves too little room for the track title, artist and time there.
  static const double widgetPreviewEdgeCoverCompact = 40;

  /// Card width below which a cover-at-the-edge preview uses the slim strip.
  static const double widgetPreviewEdgeCompactBelow = 200;

  /// Side of the rounded cover of a square-shape widget preview.
  static const double widgetPreviewSquircle = 40;

  /// Diameter of the play button in a widget preview.
  static const double widgetPreviewPlay = 44;

  /// Glyph size of the play and pause icons in a widget preview.
  static const double widgetPreviewPlayIcon = 22;

  /// Glyph size of the previous and next icons in a widget preview.
  static const double widgetPreviewControlIcon = 24;

  /// Glyph size of the demo cover shown while nothing plays.
  static const double widgetPreviewDemoIcon = 40;

  /// Diameter of an inline progress indicator.
  static const double inlineProgress = 14;

  /// Diameter of the round selection control of a duplicate row.
  static const double selectionDot = 22;

  /// Stroke of the round selection control of a duplicate row.
  static const double selectionDotStroke = 2;

  /// Glyph inside the round selection control.
  static const double selectionDotGlyph = 14;

  /// Circle behind the glyph of an onboarding screen.
  static const double onboardingIcon = 96;

  /// Launcher icon of the active preset shown on the welcome screen.
  static const double onboardingLogo = 120;

  /// Glyph inside the onboarding icon circle.
  static const double onboardingIconGlyph = 40;

  /// Height of the primary action of an onboarding screen.
  static const double onboardingButton = 56;

  /// Diameter of an inactive step dot of the onboarding.
  static const double onboardingDot = 8;

  /// Width of the active step dot of the onboarding.
  static const double onboardingDotActive = 28;

  /// Circle behind the glyph of one onboarding tip.
  static const double onboardingTipIcon = 40;
}

/// Motion durations shared by the app.
abstract final class AppDurations {
  /// Highlight change of the bottom bar.
  static const Duration navPill = Duration(milliseconds: 180);

  /// Travel of the bottom-bar highlight between two tabs.
  static const Duration navSlide = Duration(milliseconds: 260);

  /// Shrink of a bottom-bar icon while it is pressed.
  static const Duration navPress = Duration(milliseconds: 90);

  /// Cross-fade between the top-level branches of the shell.
  static const Duration branchFade = Duration(milliseconds: 220);

  /// Slide of the now-playing screen in from the mini-player.
  static const Duration playerOpen = Duration(milliseconds: 320);

  /// Slide of the now-playing screen back down to the mini-player.
  static const Duration playerClose = Duration(milliseconds: 260);

  /// Return of a swiped cover or title to its resting position.
  static const Duration playerSwipe = Duration(milliseconds: 200);

  /// Growth of the seek bar's waveform out of its plain progress line once the
  /// peaks of a track arrive, and back into the line when they go away.
  static const Duration waveformMorph = Duration(milliseconds: 320);

  /// Highlight of the active lyric line.
  static const Duration lyricsLine = Duration(milliseconds: 220);

  /// Scroll of the lyrics view down to the active line.
  static const Duration lyricsScroll = Duration(milliseconds: 400);

  /// Scroll of the queue list to the playing row when it changes.
  static const Duration queueScroll = Duration(milliseconds: 400);

  /// Pause at the start of a marquee title before each scroll loop.
  static const Duration marqueeHold = Duration(seconds: 2);

  /// Count-up of a Home statistics figure once it scrolls into view.
  static const Duration statCount = Duration(milliseconds: 600);

  /// Fade and slide between two onboarding screens.
  static const Duration onboardingStep = Duration(milliseconds: 280);

  /// Cross-fade of the most played ranking when the period or its length
  /// changes.
  static const Duration rankingSwitch = Duration(milliseconds: 260);
}
