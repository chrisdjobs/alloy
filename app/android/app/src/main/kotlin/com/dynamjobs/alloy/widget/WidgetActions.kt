package com.dynamjobs.alloy.widget

import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.util.Log
import android.view.KeyEvent
import androidx.glance.GlanceId
import androidx.glance.action.ActionParameters
import androidx.glance.appwidget.action.ActionCallback
import com.ryanheise.audioservice.AudioServicePlugin
import com.ryanheise.audioservice.MediaButtonReceiver
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/// Names shared by the Flutter bridge, the activity and the widget.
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

/**
 * Serves the `home_widget` channel on [engine].
 *
 * Called by [com.dynamjobs.alloy.MainActivity], and again by
 * [WidgetActionCallback] when it has to create the audio service's engine
 * itself: an engine built from a widget tap never goes through the activity,
 * so without this the Dart side could not mirror playback back to the widget.
 */
internal fun registerHomeWidgetChannel(engine: FlutterEngine, context: Context) {
    // The activity can be gone while the shared engine keeps running the
    // audio service, so only the application context is captured here.
    val appContext = context.applicationContext
    MethodChannel(engine.dartExecutor.binaryMessenger, HomeWidgetContract.CHANNEL)
        .setMethodCallHandler { call, result ->
            val payload = call.arguments as? Map<*, *>
            when (call.method) {
                HomeWidgetContract.METHOD_SET_PLAYBACK -> {
                    if (payload == null) {
                        result.error("invalid", "Missing playback payload", null)
                    } else {
                        AlloyWidgetUpdates.updatePlayback(appContext, payload)
                        result.success(null)
                    }
                }
                HomeWidgetContract.METHOD_SET_APPEARANCE -> {
                    if (payload == null) {
                        result.error("invalid", "Missing appearance payload", null)
                    } else {
                        AlloyWidgetUpdates.updateAppearance(appContext, payload)
                        result.success(null)
                    }
                }
                HomeWidgetContract.METHOD_SET_COVER -> {
                    if (payload == null) {
                        result.error("invalid", "Missing cover payload", null)
                    } else {
                        AlloyWidgetUpdates.updateCover(appContext, payload)
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
}

/** Key carrying which transport control was pressed. */
internal val WIDGET_ACTION_KEY = ActionParameters.Key<String>("widgetAction")

/**
 * Forwards a widget button press to Dart, waking the audio service when the
 * app's Flutter engine is gone.
 *
 * While playback runs the audio service keeps a cached Flutter engine, so the
 * action goes straight over the method channel. After the app is closed the
 * cache is empty; the press then creates and caches the audio service's engine
 * (with the widget channel attached) and forwards the press as a media button
 * to the manifest receiver, which starts the service and lets the handler
 * restore the saved queue before running the command.
 */
class WidgetActionCallback : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters,
    ) {
        val action = parameters[WIDGET_ACTION_KEY] ?: return
        val engine = FlutterEngineCache.getInstance()
            .get(AudioServicePlugin.getFlutterEngineId())
        if (engine == null) {
            // Android rebuilt the process for this tap, so no engine exists
            // yet. Create the audio service's engine here and attach the
            // widget channel before handing over: the engine the service then
            // reuses must be able to mirror playback back to the widget.
            // FlutterJNI asserts the main thread when an engine is built, and
            // Glance runs this callback off it.
            withContext(Dispatchers.Main.immediate) {
                val created = AudioServicePlugin.getFlutterEngine(
                    context.applicationContext,
                )
                registerHomeWidgetChannel(created, context)
            }
            sendMediaButton(context, action)
            return
        }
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

    /**
     * Sends [action] as the matching media button to audio_service's receiver.
     *
     * The receiver starts the audio service as a foreground service, so the
     * same command that arrives from a headset reaches the handler on a fresh
     * background isolate.
     */
    private fun sendMediaButton(context: Context, action: String) {
        val keyCode = when (action) {
            HomeWidgetContract.ACTION_TOGGLE_PLAY_PAUSE ->
                KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            HomeWidgetContract.ACTION_NEXT -> KeyEvent.KEYCODE_MEDIA_NEXT
            HomeWidgetContract.ACTION_PREVIOUS -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            else -> return
        }
        val now = SystemClock.uptimeMillis()
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
            setClass(context, MediaButtonReceiver::class.java)
            putExtra(
                Intent.EXTRA_KEY_EVENT,
                KeyEvent(now, now, KeyEvent.ACTION_DOWN, keyCode, 0),
            )
        }
        context.sendBroadcast(intent)
    }
}
