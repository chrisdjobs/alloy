package com.dynamjobs.alloy.widget

import android.content.Context
import android.util.Log
import androidx.glance.appwidget.updateAll
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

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
    private val mutex = Mutex()

    /** Stores a playback snapshot and refreshes the widget. */
    fun updatePlayback(context: Context, payload: Map<*, *>) {
        val app = context.applicationContext
        AlloyWidgetPreferences.writePlayback(app, payload)
        publish(app)
    }

    /** Stores the appearance options and refreshes the widget. */
    fun updateAppearance(context: Context, payload: Map<*, *>) {
        val app = context.applicationContext
        AlloyWidgetPreferences.writeAppearance(app, payload)
        publish(app)
    }

    /** Stores the cover bytes and refreshes the widget. */
    fun updateCover(context: Context, payload: Map<*, *>) {
        val app = context.applicationContext
        scope.launch {
            // Serialized with the refreshes so the cover files, the published
            // state and the redraw always follow the order they arrived in.
            mutex.withLock {
                try {
                    AlloyWidgetPreferences.writeCover(app, payload)
                } catch (error: Exception) {
                    Log.w("AlloyWidget", "Could not store the widget cover", error)
                    return@withLock
                }
                push(app)
            }
        }
    }

    private fun publish(context: Context) {
        scope.launch {
            mutex.withLock { push(context) }
        }
    }

    /** Publishes the latest preferences and asks Glance to redraw. */
    private suspend fun push(context: Context) {
        withContext(Dispatchers.IO) {
            try {
                AlloyWidgetState.reload(context)
                AlloyWidget().updateAll(context)
            } catch (error: Exception) {
                Log.w("AlloyWidget", "Could not update the widget", error)
            }
        }
    }
}
