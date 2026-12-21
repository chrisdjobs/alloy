package com.dynamjobs.alloy.widget

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.ColorFilter
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.action.Action
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.dynamjobs.alloy.R

@Composable
internal fun TrackText(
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
internal fun WidgetControls(
    snapshot: WidgetSnapshot,
    colors: WidgetColors,
    showPreviousNext: Boolean,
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

    // 4dp gaps keep the three controls at 132dp; layouts with a cover on the
    // left only show previous and next on wider widgets.
    Row(
        modifier = modifier,
        horizontalAlignment = if (center) {
            Alignment.CenterHorizontally
        } else {
            Alignment.Start
        },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (showPreviousNext) {
            WidgetIconButton(
                icon = R.drawable.ic_widget_previous,
                contentDescription = context.getString(R.string.widget_previous),
                tint = colors.title,
                action = previousAction,
            )
            Spacer(GlanceModifier.width(4.dp))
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
        if (showPreviousNext) {
            Spacer(GlanceModifier.width(4.dp))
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
