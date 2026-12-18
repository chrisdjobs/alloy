package com.dynamjobs.alloy.widget

import android.graphics.Bitmap
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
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
        when (snapshot.shape) {
            WidgetShape.BAR -> BarContent(snapshot, title, colors, cover)
            WidgetShape.SQUARE -> SquareContent(snapshot, title, colors, cover)
            WidgetShape.COVER_EDGE ->
                CoverEdgeContent(snapshot, title, colors, cover)
        }
    }
}

/** Wide bar: the cover and text lead into the controls. */
@Composable
private fun BarContent(
    snapshot: WidgetSnapshot,
    title: String,
    colors: WidgetColors,
    cover: Bitmap?,
) {
    val content = GlanceModifier.fillMaxSize().padding(12.dp)
    if (cover == null) {
        Row(
            modifier = content,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            TrackText(
                title = title,
                snapshot = snapshot,
                colors = colors,
                modifier = GlanceModifier.defaultWeight(),
            )
            Spacer(GlanceModifier.width(8.dp))
            WidgetControls(snapshot, colors)
        }
        return
    }
    Row(
        modifier = content,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        CoverThumbnail(cover)
        Spacer(GlanceModifier.width(8.dp))
        Column(modifier = GlanceModifier.defaultWeight().fillMaxHeight()) {
            TrackText(
                title = title,
                snapshot = snapshot,
                colors = colors,
                modifier = GlanceModifier.fillMaxWidth(),
            )
            Spacer(GlanceModifier.defaultWeight())
            WidgetControls(snapshot, colors)
        }
    }
}

/** Square card: the cover and text sit on top of the controls. */
@Composable
private fun SquareContent(
    snapshot: WidgetSnapshot,
    title: String,
    colors: WidgetColors,
    cover: Bitmap?,
) {
    Column(modifier = GlanceModifier.fillMaxSize().padding(12.dp)) {
        if (cover == null) {
            TrackText(
                title = title,
                snapshot = snapshot,
                colors = colors,
                modifier = GlanceModifier.fillMaxWidth(),
            )
        } else {
            Row(
                modifier = GlanceModifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                CoverThumbnail(cover)
                Spacer(GlanceModifier.width(8.dp))
                TrackText(
                    title = title,
                    snapshot = snapshot,
                    colors = colors,
                    modifier = GlanceModifier.defaultWeight(),
                )
            }
        }
        Spacer(GlanceModifier.defaultWeight())
        WidgetControls(
            snapshot,
            colors,
            modifier = GlanceModifier.fillMaxWidth(),
            center = true,
        )
    }
}

/** The cover flush against the left edge, with text and controls beside it. */
@Composable
private fun CoverEdgeContent(
    snapshot: WidgetSnapshot,
    title: String,
    colors: WidgetColors,
    cover: Bitmap?,
) {
    if (cover == null) {
        Column(modifier = GlanceModifier.fillMaxSize().padding(12.dp)) {
            TrackText(
                title = title,
                snapshot = snapshot,
                colors = colors,
                modifier = GlanceModifier.fillMaxWidth(),
            )
            Spacer(GlanceModifier.defaultWeight())
            WidgetControls(
                snapshot,
                colors,
                modifier = GlanceModifier.fillMaxWidth(),
                center = true,
            )
        }
        return
    }
    Row(modifier = GlanceModifier.fillMaxSize()) {
        Image(
            provider = ImageProvider(cover),
            contentDescription = null,
            modifier = GlanceModifier.width(64.dp).fillMaxHeight(),
            contentScale = ContentScale.Crop,
        )
        Column(
            modifier = GlanceModifier.defaultWeight()
                .fillMaxHeight()
                .padding(start = 10.dp, top = 12.dp, end = 12.dp, bottom = 12.dp),
        ) {
            TrackText(
                title = title,
                snapshot = snapshot,
                colors = colors,
                modifier = GlanceModifier.fillMaxWidth(),
            )
            Spacer(GlanceModifier.defaultWeight())
            WidgetControls(
                snapshot,
                colors,
                modifier = GlanceModifier.fillMaxWidth(),
                center = true,
            )
        }
    }
}

@Composable
private fun CoverThumbnail(cover: Bitmap) {
    Image(
        provider = ImageProvider(cover),
        contentDescription = null,
        modifier = GlanceModifier.size(48.dp).cornerRadius(12.dp),
        contentScale = ContentScale.Crop,
    )
}
