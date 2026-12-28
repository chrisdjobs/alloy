package com.dynamjobs.alloy

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Receives audio files other apps ask Alloy to open.
 *
 * The launch intent can arrive before Dart has a channel handler (cold start)
 * and new files arrive through [MainActivity.onNewIntent] while the app runs.
 * The file waits in [pending] until Dart pulls it with `takePendingOpen`, so
 * nothing is lost while Flutter starts.
 */
internal class ExternalAudioChannel(
    private val context: Context,
    engine: FlutterEngine,
) {
    private val channel = MethodChannel(
        engine.dartExecutor.binaryMessenger,
        CHANNEL,
    )

    /** Last file waiting for Dart to pull it. */
    private var pending: Map<String, Any?>? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method != "takePendingOpen") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val open = pending
            pending = null
            result.success(open)
        }
    }

    /**
     * Stores the audio file carried by [intent], when it has one.
     *
     * Returns whether the intent was consumed, so the activity can drop its
     * data and a later recreation does not replay the same file.
     */
    fun open(intent: Intent?): Boolean {
        if (intent?.action != Intent.ACTION_VIEW) return false
        val uri = intent.data ?: return false
        pending = mapOf("uri" to uri.toString(), "path" to pathOf(uri))
        channel.invokeMethod("opened", null)
        return true
    }

    /**
     * File path behind [uri], when it can be derived without storage access.
     *
     * Files on shared storage arrive as `content://` URIs; translating the
     * provider's document id keeps them readable by path. Anything else keeps
     * a null path and is opened through the intent's URI grant instead.
     */
    @Suppress("DEPRECATION")
    private fun pathOf(uri: Uri): String? {
        return when (uri.scheme) {
            "file" -> uri.path
            "content" -> documentsPath(uri) ?: mediaStorePath(uri)
            else -> null
        }
    }

    private fun documentsPath(uri: Uri): String? {
        if (uri.authority != EXTERNAL_STORAGE_AUTHORITY) return null
        val documentId = try {
            DocumentsContract.getDocumentId(uri)
        } catch (error: Exception) {
            return null
        }
        val separator = documentId.indexOf(':')
        if (separator <= 0) return null
        val volume = documentId.substring(0, separator)
        val relative = documentId.substring(separator + 1)
        val root = when {
            volume == "primary" -> Environment.getExternalStorageDirectory()
            VOLUME_ID.matches(volume) -> File("/storage", volume)
            else -> return null
        }
        return File(root, relative).absolutePath
    }

    private fun mediaStorePath(uri: Uri): String? {
        return try {
            context.contentResolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns.DATA),
                null,
                null,
                null,
            )?.use { cursor ->
                if (!cursor.moveToFirst()) return@use null
                val column = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
                if (column < 0) null else cursor.getString(column)
            }
        } catch (error: Exception) {
            null
        }
    }

    private companion object {
        const val CHANNEL = "com.dynamjobs.alloy/open_audio"
        const val EXTERNAL_STORAGE_AUTHORITY = "com.android.externalstorage.documents"
        val VOLUME_ID = Regex("^[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}$")
    }
}

/** Registers the external audio channel on [engine]. */
internal fun registerExternalAudioChannel(
    engine: FlutterEngine,
    context: Context,
): ExternalAudioChannel = ExternalAudioChannel(context, engine)
