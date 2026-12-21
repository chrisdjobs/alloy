package com.dynamjobs.alloy.widget

import android.content.Context
import androidx.compose.runtime.collectAsState
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceId
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.provideContent

/** Android home-screen widget with playback controls and the current track. */
class AlloyWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Responsive(RESPONSIVE_SIZES)

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        // A fresh process has no live state yet; seed it from the persisted
        // mirror so the widget draws the last track right away.
        AlloyWidgetState.seed(context.applicationContext)
        provideContent {
            val state = AlloyWidgetState.renderState.collectAsState().value
            if (state != null) {
                WidgetContent(state.snapshot, state.cover, state.backdrop)
            }
        }
    }
}

/** Receiver Glance uses to discover and update the widget. */
class AlloyWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = AlloyWidget()
}

/**
 * Sizes the widget composes for; the launcher picks the best fitting one.
 *
 * They cover the widget info's minimum (180 x 110 dp), the narrowest resize
 * limit (140 x 60 dp), wide bars and squares tall enough to stack the
 * controls (two rows are about 230 dp tall). The 340 dp column is a full
 * five-cell row, wide enough for previous and next beside a cover.
 */
internal val RESPONSIVE_SIZES: Set<DpSize> = setOf(
    DpSize(140.dp, 60.dp),
    DpSize(180.dp, 110.dp),
    DpSize(250.dp, 110.dp),
    DpSize(140.dp, 180.dp),
    DpSize(250.dp, 180.dp),
    DpSize(250.dp, 250.dp),
    DpSize(340.dp, 110.dp),
    DpSize(340.dp, 180.dp),
    DpSize(340.dp, 250.dp),
)
