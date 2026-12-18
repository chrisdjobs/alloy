package com.dynamjobs.alloy.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.graphics.ColorUtils
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.action.Action
import androidx.glance.action.actionParametersOf
import androidx.glance.action.actionStartActivity
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.dynamjobs.alloy.MainActivity
import com.dynamjobs.alloy.R

/** Android home-screen widget with playback controls and the current track. */
class AlloyWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val snapshot = AlloyWidgetPreferences.read(context)
        provideContent { WidgetContent(snapshot) }
    }
}

/** Receiver Glance uses to discover and update the widget. */
class AlloyWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = AlloyWidget()
}

@Composable
private fun WidgetContent(snapshot: WidgetSnapshot) {
    val context = LocalContext.current
    val colors = colorsFor(snapshot)
    val title = snapshot.title.ifBlank {
        context.getString(R.string.widget_nothing_playing)
    }
    val root = GlanceModifier.fillMaxSize()
        .background(ColorProvider(Color(COLOR_BACKGROUND)))
        .cornerRadius(16.dp)
        .padding(12.dp)
        .appWidgetBackground()
        .clickable(actionStartActivity<MainActivity>())

    // Phase 1 has no cover: both cover shapes stack text over centered
    // controls until artwork fills the square or the left edge.
    when (snapshot.shape) {
        WidgetShape.BAR -> Row(
            modifier = root,
            horizontalAlignment = Alignment.Start,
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
        WidgetShape.SQUARE, WidgetShape.COVER_EDGE -> Column(
            modifier = root,
            verticalAlignment = Alignment.Top,
            horizontalAlignment = Alignment.Start,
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
private fun TrackText(
    title: String,
    snapshot: WidgetSnapshot,
    colors: WidgetColors,
    modifier: GlanceModifier = GlanceModifier,
) {
    Column(modifier = modifier) {
        Text(
            text = title,
            modifier = GlanceModifier.fillMaxWidth(),
            style = TextStyle(
                color = ColorProvider(Color(colors.title)),
                fontSize = 15.sp,
                fontWeight = FontWeight.Bold,
            ),
            maxLines = 1,
        )
        if (snapshot.artist.isNotBlank()) {
            Text(
                text = snapshot.artist,
                modifier = GlanceModifier.fillMaxWidth(),
                style = TextStyle(
                    color = ColorProvider(Color(colors.secondary)),
                    fontSize = 13.sp,
                ),
                maxLines = 1,
            )
        }
        if (snapshot.timeEnabled) {
            Text(
                text = "${formatMillis(snapshot.positionMs)} / " +
                    formatMillis(snapshot.durationMs),
                modifier = GlanceModifier.fillMaxWidth(),
                style = TextStyle(
                    color = ColorProvider(Color(colors.secondary)),
                    fontSize = 12.sp,
                ),
                maxLines = 1,
            )
        }
    }
}

@Composable
private fun WidgetControls(
    snapshot: WidgetSnapshot,
    colors: WidgetColors,
    modifier: GlanceModifier = GlanceModifier,
    center: Boolean = false,
) {
    val context = LocalContext.current
    val toggleAction = actionRunCallback<WidgetActionCallback>(
        actionParametersOf(
            WIDGET_ACTION_KEY to HomeWidgetContract.ACTION_TOGGLE_PLAY_PAUSE,
        ),
    )
    val previousAction = actionRunCallback<WidgetActionCallback>(
        actionParametersOf(WIDGET_ACTION_KEY to HomeWidgetContract.ACTION_PREVIOUS),
    )
    val nextAction = actionRunCallback<WidgetActionCallback>(
        actionParametersOf(WIDGET_ACTION_KEY to HomeWidgetContract.ACTION_NEXT),
    )
    val playDescription = context.getString(
        if (snapshot.playing) R.string.widget_pause else R.string.widget_play,
    )

    Row(
        modifier = modifier,
        horizontalAlignment = if (center) {
            Alignment.CenterHorizontally
        } else {
            Alignment.Start
        },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (snapshot.previousNextEnabled) {
            WidgetIconButton(
                icon = R.drawable.ic_widget_previous,
                contentDescription = context.getString(R.string.widget_previous),
                tint = colors.title,
                action = previousAction,
            )
            Spacer(GlanceModifier.width(8.dp))
        }
        Box(
            modifier = GlanceModifier
                .size(44.dp)
                .background(
                    ColorProvider(Color(colors.playButtonBackground)),
                )
                .cornerRadius(22.dp)
                .clickable(toggleAction),
            contentAlignment = Alignment.Center,
        ) {
            Image(
                ImageProvider(
                    if (snapshot.playing) {
                        R.drawable.ic_widget_pause
                    } else {
                        R.drawable.ic_widget_play
                    },
                ),
                playDescription,
                modifier = GlanceModifier.size(22.dp),
                colorFilter = ColorFilter.tint(
                    ColorProvider(Color(colors.playButtonIcon)),
                ),
            )
        }
        if (snapshot.previousNextEnabled) {
            Spacer(GlanceModifier.width(8.dp))
            WidgetIconButton(
                icon = R.drawable.ic_widget_next,
                contentDescription = context.getString(R.string.widget_next),
                tint = colors.title,
                action = nextAction,
            )
        }
    }
}

@Composable
private fun WidgetIconButton(
    icon: Int,
    contentDescription: String,
    tint: Int,
    action: Action,
) {
    Box(
        modifier = GlanceModifier.size(40.dp).clickable(action),
        contentAlignment = Alignment.Center,
    ) {
        Image(
            ImageProvider(icon),
            contentDescription,
            modifier = GlanceModifier.size(24.dp),
            colorFilter = ColorFilter.tint(ColorProvider(Color(tint))),
        )
    }
}

/** Colors derived from the resolved accent and play-button choice. */
private data class WidgetColors(
    val title: Int,
    val secondary: Int,
    val playButtonBackground: Int,
    val playButtonIcon: Int,
)

private fun colorsFor(snapshot: WidgetSnapshot): WidgetColors {
    val background = when (snapshot.playButton) {
        WidgetPlayButton.WHITE -> COLOR_WHITE
        WidgetPlayButton.ACCENT -> snapshot.accentArgb
    }
    return WidgetColors(
        title = COLOR_TEXT_PRIMARY,
        secondary = COLOR_TEXT_SECONDARY,
        playButtonBackground = background,
        playButtonIcon = onColor(background),
    )
}

/**
 * Icon color readable on [argb]; mirrors `AppTheme.dark`'s `onPrimary` rule
 * so a light or dark cover-derived accent keeps the glyph visible.
 */
private fun onColor(argb: Int): Int {
    val luminance = ColorUtils.calculateLuminance(argb)
    val isLight = (luminance + 0.05) * (luminance + 0.05) > 0.05 * 1.05
    return if (isLight) COLOR_ON_ACCENT else COLOR_TEXT_PRIMARY
}

/** Elapsed or total time as "m:ss", "h:mm:ss" past an hour, or placeholder. */
internal fun formatMillis(ms: Long): String {
    if (ms < 0) return "--:--"
    val totalSeconds = ms / 1000
    val hours = totalSeconds / 3600
    val minutes = (totalSeconds % 3600) / 60
    val seconds = totalSeconds % 60
    val secondsText = seconds.toString().padStart(2, '0')
    return if (hours == 0L) {
        "$minutes:$secondsText"
    } else {
        "$hours:${minutes.toString().padStart(2, '0')}:$secondsText"
    }
}

private val COLOR_BACKGROUND = 0xFF1A1A1A.toInt()
private val COLOR_TEXT_PRIMARY = 0xFFF4F1EA.toInt()
private val COLOR_TEXT_SECONDARY = 0xFFA8A29A.toInt()
private val COLOR_ON_ACCENT = 0xFF0D0D0D.toInt()
private val COLOR_WHITE = 0xFFFFFFFF.toInt()
