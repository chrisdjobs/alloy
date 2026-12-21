package com.dynamjobs.alloy.widget

import android.graphics.Bitmap
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.actionStartActivity
import androidx.glance.action.clickable
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.ContentScale
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxHeight
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.unit.ColorProvider
import com.dynamjobs.alloy.MainActivity
import com.dynamjobs.alloy.R

/** Width from which the text and the controls fit side by side. */
private val WIDE_MIN_WIDTH = 200.dp

/**
 * Width from which the three controls fit beside a cover on the left.
 *
 * The square thumbnail or the edge strip leaves the track text less room, so
 * previous and next only appear once the widget is wide enough for both.
 */
private val COVER_WIDE_MIN_WIDTH = 300.dp

/**
 * Height from which the square and edge shapes stack the controls under the
 * track text.
 *
 * A one-row widget is about 110 dp tall: title, artist and time plus the
 * controls only fit side by side there, so tall cards stack them.
 */
private val STACKED_MIN_HEIGHT = 160.dp

/** Width of the flush cover strip of the cover-at-the-edge shape. */
private val EDGE_COVER_WIDTH = 64.dp

/** Side of the rounded cover of the square shape in a tall card. */
private val SQUARE_COVER_LARGE = 64.dp

/** Side of the rounded cover of the square shape in a one-row card. */
private val SQUARE_COVER_SMALL = 48.dp

/** Width of the controls row when only the play button is shown. */
private val CONTROLS_PLAY_ONLY_WIDTH = 44.dp

/** Width of the controls row with previous, play and next (40 + 4 + 44 + 4 + 40). */
private val CONTROLS_WITH_PREVIOUS_NEXT_WIDTH = 132.dp

private fun controlsWidth(showPreviousNext: Boolean): Dp =
    if (showPreviousNext) CONTROLS_WITH_PREVIOUS_NEXT_WIDTH else CONTROLS_PLAY_ONLY_WIDTH

/** Title width inside a row whose content width is left beside the controls. */
private fun wideTitleWidth(contentWidth: Dp, showPreviousNext: Boolean): Dp =
    contentWidth - 8.dp - controlsWidth(showPreviousNext)

@Composable
internal fun WidgetContent(
    snapshot: WidgetSnapshot,
    cover: Bitmap?,
    backdrop: Bitmap?,
) {
    val context = LocalContext.current
    val colors = colorsFor(snapshot)
    val title = snapshot.title.ifBlank {
        context.getString(R.string.widget_nothing_playing)
    }
    val size = LocalSize.current
    val stacked = size.height >= STACKED_MIN_HEIGHT
    // Each shape places the cover differently: the bar paints it across the
    // whole card, the square shows a rounded thumbnail on the left and the
    // edge a flush strip.
    val barCover = if (snapshot.shape == WidgetShape.BAR) cover else null
    val hasLeadingCover =
        cover != null && snapshot.shape != WidgetShape.BAR
    val wideMinWidth =
        if (hasLeadingCover) COVER_WIDE_MIN_WIDTH else WIDE_MIN_WIDTH
    val showPreviousNext =
        snapshot.previousNextEnabled && size.width >= wideMinWidth
    val root = GlanceModifier.fillMaxSize()
        .background(ColorProvider(Color(backgroundColor(snapshot))))
        .cornerRadius(16.dp)
        .appWidgetBackground()
        .clickable(actionStartActivity<MainActivity>())

    Box(modifier = root) {
        if (backdrop != null) {
            Image(
                provider = ImageProvider(backdrop),
                contentDescription = null,
                modifier = GlanceModifier.fillMaxSize(),
                contentScale = ContentScale.FillBounds,
            )
            // Same darkening scrim the app paints over its blurred cover.
            Box(
                modifier = GlanceModifier.fillMaxSize()
                    .background(ColorProvider(Color(COLOR_BLUR_SCRIM))),
            ) {}
        }
        if (barCover != null) {
            Image(
                provider = ImageProvider(barCover),
                contentDescription = null,
                modifier = GlanceModifier.fillMaxSize(),
                contentScale = ContentScale.Crop,
            )
            // Translucent veil in the cover's darkened tint keeps text legible.
            Box(
                modifier = GlanceModifier.fillMaxSize()
                    .background(ColorProvider(Color(coverVeilColor(snapshot)))),
            ) {}
        }
        when (snapshot.shape) {
            WidgetShape.BAR ->
                WideContent(
                    snapshot,
                    title,
                    colors,
                    showPreviousNext,
                    titleWidth = wideTitleWidth(size.width - 24.dp, showPreviousNext),
                )
            WidgetShape.SQUARE -> SquareContent(
                snapshot,
                title,
                colors,
                cover,
                showPreviousNext,
                stacked,
            )
            WidgetShape.COVER_EDGE -> CoverEdgeContent(
                snapshot,
                title,
                colors,
                cover,
                showPreviousNext,
                stacked,
            )
        }
    }
}

/** Wide row: track text on the left, controls on the right. */
@Composable
private fun WideContent(
    snapshot: WidgetSnapshot,
    title: String,
    colors: WidgetColors,
    showPreviousNext: Boolean,
    titleWidth: Dp,
    modifier: GlanceModifier = GlanceModifier.fillMaxSize().padding(12.dp),
) {
    Row(
        modifier = modifier,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        TrackText(
            title = title,
            snapshot = snapshot,
            colors = colors,
            titleWidth = titleWidth,
            modifier = GlanceModifier.defaultWeight(),
        )
        Spacer(GlanceModifier.width(8.dp))
        WidgetControls(snapshot, colors, showPreviousNext)
    }
}

/** Tall card: track text top-left, controls along the bottom. */
@Composable
private fun TallContent(
    snapshot: WidgetSnapshot,
    title: String,
    colors: WidgetColors,
    showPreviousNext: Boolean,
    titleWidth: Dp,
    modifier: GlanceModifier = GlanceModifier.fillMaxSize().padding(12.dp),
) {
    Column(modifier = modifier) {
        TrackText(
            title = title,
            snapshot = snapshot,
            colors = colors,
            titleWidth = titleWidth,
            modifier = GlanceModifier.fillMaxWidth(),
        )
        Spacer(GlanceModifier.defaultWeight())
        WidgetControls(
            snapshot,
            colors,
            showPreviousNext,
            modifier = GlanceModifier.fillMaxWidth(),
            center = true,
        )
    }
}

/** Square shape: rounded cover on the left of the text, controls below or right. */
@Composable
private fun SquareContent(
    snapshot: WidgetSnapshot,
    title: String,
    colors: WidgetColors,
    cover: Bitmap?,
    showPreviousNext: Boolean,
    stacked: Boolean,
) {
    val width = LocalSize.current.width
    if (cover == null) {
        if (stacked) {
            TallContent(
                snapshot,
                title,
                colors,
                showPreviousNext,
                titleWidth = width - 24.dp,
            )
        } else {
            WideContent(
                snapshot,
                title,
                colors,
                showPreviousNext,
                titleWidth = wideTitleWidth(width - 24.dp, showPreviousNext),
            )
        }
        return
    }
    if (stacked) {
        val titleWidth = width - 24.dp - SQUARE_COVER_LARGE - 12.dp
        Column(modifier = GlanceModifier.fillMaxSize().padding(12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                CoverThumb(cover, SQUARE_COVER_LARGE)
                Spacer(GlanceModifier.width(12.dp))
                TrackText(
                    title = title,
                    snapshot = snapshot,
                    colors = colors,
                    titleWidth = titleWidth,
                    modifier = GlanceModifier.defaultWeight(),
                )
            }
            Spacer(GlanceModifier.defaultWeight())
            WidgetControls(
                snapshot,
                colors,
                showPreviousNext,
                modifier = GlanceModifier.fillMaxWidth(),
                center = true,
            )
        }
    } else {
        val titleWidth = wideTitleWidth(
            width - 24.dp - SQUARE_COVER_SMALL - 10.dp,
            showPreviousNext,
        )
        Row(
            modifier = GlanceModifier.fillMaxSize().padding(12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            CoverThumb(cover, SQUARE_COVER_SMALL)
            Spacer(GlanceModifier.width(10.dp))
            TrackText(
                title = title,
                snapshot = snapshot,
                colors = colors,
                titleWidth = titleWidth,
                modifier = GlanceModifier.defaultWeight(),
            )
            Spacer(GlanceModifier.width(8.dp))
            WidgetControls(snapshot, colors, showPreviousNext)
        }
    }
}

/** Rounded cover thumbnail; the bitmap already carries the corner radius. */
@Composable
private fun CoverThumb(cover: Bitmap, side: Dp) {
    Image(
        provider = ImageProvider(cover),
        contentDescription = null,
        modifier = GlanceModifier.size(side),
        contentScale = ContentScale.Crop,
    )
}

/** The cover flush against the left edge, with content beside it. */
@Composable
private fun CoverEdgeContent(
    snapshot: WidgetSnapshot,
    title: String,
    colors: WidgetColors,
    cover: Bitmap?,
    showPreviousNext: Boolean,
    stacked: Boolean,
) {
    val width = LocalSize.current.width
    if (cover == null) {
        if (stacked) {
            TallContent(
                snapshot,
                title,
                colors,
                showPreviousNext,
                titleWidth = width - 24.dp,
            )
        } else {
            WideContent(
                snapshot,
                title,
                colors,
                showPreviousNext,
                titleWidth = wideTitleWidth(width - 24.dp, showPreviousNext),
            )
        }
        return
    }
    val innerWidth = width - EDGE_COVER_WIDTH - 10.dp - 12.dp
    Row(modifier = GlanceModifier.fillMaxSize()) {
        Image(
            provider = ImageProvider(cover),
            contentDescription = null,
            modifier = GlanceModifier.width(EDGE_COVER_WIDTH).fillMaxHeight(),
            contentScale = ContentScale.Crop,
        )
        Box(
            modifier = GlanceModifier.defaultWeight().fillMaxHeight(),
        ) {
            val inner = GlanceModifier
                .fillMaxSize()
                .padding(start = 10.dp, top = 12.dp, end = 12.dp, bottom = 12.dp)
            if (stacked) {
                TallContent(
                    snapshot,
                    title,
                    colors,
                    showPreviousNext,
                    titleWidth = innerWidth,
                    modifier = inner,
                )
            } else {
                WideContent(
                    snapshot,
                    title,
                    colors,
                    showPreviousNext,
                    titleWidth = wideTitleWidth(innerWidth, showPreviousNext),
                    modifier = inner,
                )
            }
        }
    }
}
