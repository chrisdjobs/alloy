package com.dynamjobs.alloy.widget

import android.content.Context
import androidx.compose.runtime.collectAsState
import androidx.glance.GlanceId
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.provideContent

/** Android home-screen widget with playback controls and the current track. */
class AlloyWidget : GlanceAppWidget() {
    // Exact sizing hands the widget its real bounds, so the title box width
    // for the marquee and the stacked/previous-next thresholds follow what the
    // launcher actually draws instead of a fixed preset.
    override val sizeMode = SizeMode.Exact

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
