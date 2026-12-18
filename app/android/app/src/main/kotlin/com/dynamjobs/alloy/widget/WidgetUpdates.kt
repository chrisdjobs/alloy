package com.dynamjobs.alloy.widget

import android.content.Context
import android.util.Log
import androidx.glance.appwidget.updateAll
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/**
 * Writes Dart payloads into the widget preferences and asks Glance to redraw
 * every instance.
 *
 * The scope lives as long as the process, not the activity: the shared Flutter
 * engine outlives `MainActivity` while the audio service keeps playing, and
 * widget updates must keep arriving then.
 */
internal object AlloyWidgetUpdates {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    /** Stores a playback snapshot and refreshes the widget. */
    fun updatePlayback(context: Context, payload: Map<*, *>) {
        val app = context.applicationContext
        AlloyWidgetPreferences.writePlayback(app, payload)
        refresh(app)
    }

    /** Stores the appearance options and refreshes the widget. */
    fun updateAppearance(context: Context, payload: Map<*, *>) {
        val app = context.applicationContext
        AlloyWidgetPreferences.writeAppearance(app, payload)
        refresh(app)
    }

    private fun refresh(context: Context) {
        scope.launch {
            try {
                AlloyWidget().updateAll(context)
            } catch (error: Exception) {
                Log.w("AlloyWidget", "Could not update the widget", error)
            }
        }
    }
}
