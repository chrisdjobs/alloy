package com.dynamjobs.alloy.widget

import android.content.Context
import android.util.Log
import androidx.glance.GlanceId
import androidx.glance.action.ActionParameters
import androidx.glance.appwidget.action.ActionCallback
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Names shared by the Flutter bridge, the activity and the widget. */
internal object HomeWidgetContract {
    const val CHANNEL = "com.dynamjobs.alloy/home_widget"
    const val METHOD_SET_PLAYBACK = "setPlayback"
    const val METHOD_SET_APPEARANCE = "setAppearance"
    const val METHOD_SET_COVER = "setCover"
    const val METHOD_PLAYBACK_ACTION = "playbackAction"
    const val ACTION_TOGGLE_PLAY_PAUSE = "togglePlayPause"
    const val ACTION_NEXT = "next"
    const val ACTION_PREVIOUS = "previous"
}

/** Key carrying which transport control was pressed. */
internal val WIDGET_ACTION_KEY = ActionParameters.Key<String>("widgetAction")

/**
 * Forwards a widget button press to Dart through the cached Flutter engine.
 *
 * Widget controls reach playback only while the app's Flutter engine is alive
 * (the audio service keeps it cached during playback); without it there is no
 * Dart isolate to receive the command, so the tap is ignored.
 */
class WidgetActionCallback : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters,
    ) {
        val action = parameters[WIDGET_ACTION_KEY] ?: return
        val engine = FlutterEngineCache.getInstance()
            .get(AudioServicePlugin.getFlutterEngineId()) ?: return
        withContext(Dispatchers.Main.immediate) {
            try {
                MethodChannel(
                    engine.dartExecutor.binaryMessenger,
                    HomeWidgetContract.CHANNEL,
                ).invokeMethod(
                    HomeWidgetContract.METHOD_PLAYBACK_ACTION,
                    mapOf("action" to action),
                )
            } catch (error: Exception) {
                Log.w("AlloyWidget", "Could not forward widget action $action", error)
            }
        }
    }
}
