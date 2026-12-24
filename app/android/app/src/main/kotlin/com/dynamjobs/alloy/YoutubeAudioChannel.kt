package com.dynamjobs.alloy

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Downloads YouTube Music tracks on device with yt-dlp.
 *
 * Uses youtubedl-android's bundled Python runtime and runtime-updatable
 * yt-dlp, so extraction keeps working without an app update. Only the native
 * M4A stream is fetched: no FFmpeg module is bundled and nothing is
 * transcoded.
 */
internal class YoutubeAudioChannel(
    context: Context,
    engine: FlutterEngine,
) {
    private val appContext = context.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor: ExecutorService = Executors.newCachedThreadPool()
    private val channel = MethodChannel(
        engine.dartExecutor.binaryMessenger,
        CHANNEL,
    )
    private val progressChannel = EventChannel(
        engine.dartExecutor.binaryMessenger,
        PROGRESS_CHANNEL,
    )
    private val activeTasks = ConcurrentHashMap.newKeySet<String>()
    private val cancelledTasks = ConcurrentHashMap.newKeySet<String>()

    @Volatile
    private var initialized = false

    @Volatile
    private var progressSink: EventChannel.EventSink? = null

    init {
        progressChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                progressSink = events
            }

            override fun onCancel(arguments: Any?) {
                progressSink = null
            }
        })
        channel.setMethodCallHandler(::onMethodCall)
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "downloadAudio" -> {
                val watchUrl = call.argument<String>("watchUrl")
                val outputPath = call.argument<String>("outputPath")
                val taskId = call.argument<String>("taskId")
                if (watchUrl == null || outputPath == null || taskId == null) {
                    result.error("invalid", "Missing watchUrl, outputPath or taskId", null)
                    return
                }
                activeTasks.add(taskId)
                executor.execute {
                    try {
                        if (cancelledTasks.remove(taskId)) {
                            throw YoutubeDL.CanceledException()
                        }
                        val path = downloadAudio(watchUrl, outputPath, taskId)
                        mainHandler.post { result.success(path) }
                    } catch (error: YoutubeDL.CanceledException) {
                        cleanup(outputPath)
                        mainHandler.post { result.error("CANCELLED", "cancelled", null) }
                    } catch (error: Exception) {
                        cleanup(outputPath)
                        mainHandler.post {
                            result.error(
                                "YTDLP_ERROR",
                                error.message ?: error.javaClass.simpleName,
                                null,
                            )
                        }
                    } finally {
                        activeTasks.remove(taskId)
                        cancelledTasks.remove(taskId)
                    }
                }
            }
            "cancel" -> {
                val taskId = call.argument<String>("taskId")
                if (taskId == null) {
                    result.error("invalid", "Missing taskId", null)
                    return
                }
                // Cancelling runs off the download executor so it can stop the
                // process while the download call is blocked waiting for it.
                Thread {
                    val destroyed = try {
                        YoutubeDL.getInstance().destroyProcessById(taskId)
                    } catch (error: Exception) {
                        false
                    }
                    // The request may still be waiting for init; remember the
                    // cancellation so it does not start yt-dlp afterwards.
                    if (!destroyed && activeTasks.contains(taskId)) {
                        cancelledTasks.add(taskId)
                    }
                    mainHandler.post { result.success(destroyed || cancelledTasks.contains(taskId)) }
                }.start()
            }
            else -> result.notImplemented()
        }
    }

    @Synchronized
    private fun ensureInitialized() {
        if (initialized) return
        YoutubeDL.getInstance().init(appContext)
        updateIfReachable()
        initialized = true
    }

    private fun updateIfReachable() {
        if (!isUpdateServerReachable()) {
            Log.i(TAG, "Update server unreachable; keeping the bundled yt-dlp")
            return
        }
        try {
            YoutubeDL.getInstance().updateYoutubeDL(
                appContext,
                YoutubeDL.UpdateChannel.STABLE,
            )
        } catch (error: Exception) {
            // The bundled or previous copy still works; failures surface when
            // a download is attempted.
            Log.w(TAG, "Could not update yt-dlp; keeping the current copy", error)
        }
    }

    private fun isUpdateServerReachable(): Boolean {
        var connection: HttpURLConnection? = null
        return try {
            connection = URL(UPDATE_API).openConnection() as HttpURLConnection
            connection.connectTimeout = 4000
            connection.readTimeout = 4000
            connection.responseCode in 200..399
        } catch (error: Exception) {
            false
        } finally {
            connection?.disconnect()
        }
    }

    private fun downloadAudio(watchUrl: String, outputPath: String, taskId: String): String {
        ensureInitialized()
        if (cancelledTasks.contains(taskId)) throw YoutubeDL.CanceledException()
        File(outputPath).parentFile?.mkdirs()
        deleteQuietly("$outputPath.part")
        val request = YoutubeDLRequest(watchUrl).apply {
            addOption("--no-playlist")
            addOption("-f", "bestaudio[ext=m4a]")
            addOption("-o", escapeTemplate(outputPath))
            addOption("--newline")
            addOption(
                "--progress-template",
                "download:ALLOY %(progress.downloaded_bytes)s %(progress.total_bytes)s",
            )
        }
        YoutubeDL.getInstance().execute(request, taskId) { _, _, line ->
            val match = PROGRESS_LINE.find(line)
            if (match != null) {
                val received = match.groupValues[1].toIntOrNull()
                if (received != null) {
                    val total = match.groupValues[2].toIntOrNull() ?: 0
                    mainHandler.post {
                        progressSink?.success(
                            mapOf(
                                "taskId" to taskId,
                                "received" to received,
                                "total" to total,
                            ),
                        )
                    }
                }
            }
        }
        val file = File(outputPath)
        if (!file.exists()) {
            throw IllegalStateException("yt-dlp finished but wrote no audio file")
        }
        return file.absolutePath
    }

    /**
     * yt-dlp reads `%` in the output path as a template field; a literal `%`
     * character in a song title must be doubled.
     */
    private fun escapeTemplate(path: String): String = path.replace("%", "%%")

    private fun cleanup(outputPath: String) {
        deleteQuietly("$outputPath.part")
        deleteQuietly(outputPath)
    }

    private fun deleteQuietly(path: String) {
        try {
            File(path).delete()
        } catch (_: Exception) {
        }
    }

    private companion object {
        const val TAG = "AlloyYoutubeAudio"
        const val CHANNEL = "com.dynamjobs.alloy/youtube_audio"
        const val PROGRESS_CHANNEL = "com.dynamjobs.alloy/youtube_audio/progress"
        const val UPDATE_API = "https://api.github.com/repos/yt-dlp/yt-dlp/releases/latest"
        val PROGRESS_LINE = Regex("^ALLOY (\\d+) (\\d+|NA|None)\\b.*")
    }
}

/** Registers the YouTube Music audio download channel on [engine]. */
internal fun registerYoutubeAudioChannel(engine: FlutterEngine, context: Context) {
    YoutubeAudioChannel(context, engine)
}
