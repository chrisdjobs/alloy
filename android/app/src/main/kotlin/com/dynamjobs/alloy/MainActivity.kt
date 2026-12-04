package com.dynamjobs.alloy

import android.annotation.TargetApi
import android.app.Activity
import android.content.ComponentName
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.StatFs
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {
    /** Deletion waiting for the user's answer to the system prompt. */
    private var pendingDelete: PendingDelete? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEDIA_STORE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listAudioFiles" -> {
                        // Walking the media index can take a while on a large
                        // library, so the query runs off the platform thread.
                        Thread {
                            try {
                                val paths = queryAudioFiles()
                                runOnUiThread { result.success(paths) }
                            } catch (error: Exception) {
                                runOnUiThread { result.error("media_store", error.message, null) }
                            }
                        }.start()
                    }
                    "deleteAudioFiles" -> {
                        val paths = call.argument<List<String>>("paths")
                        if (paths == null) {
                            result.error("invalid", "Missing file paths", null)
                        } else {
                            try {
                                deleteAudioFiles(paths, result)
                            } catch (error: Exception) {
                                pendingDelete = null
                                result.error("delete_failed", error.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STORAGE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "freeBytes") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    result.success(StatFs(filesDir.absolutePath).availableBytes)
                } catch (error: Exception) {
                    result.error("storage", error.message, null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_ICON_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "setIcon") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val id = call.argument<String>("id")
                if (id == null) {
                    result.error("invalid", "Missing icon id", null)
                    return@setMethodCallHandler
                }
                try {
                    applyIcon(id)
                    result.success(null)
                } catch (error: Exception) {
                    result.error("icon", error.message, null)
                }
            }
    }

    /**
     * Deletes [paths] and answers with the files still on disk.
     *
     * A file the app owns is removed right away. The rest is collected into one
     * system request: Android only lets the user approve deleting media owned
     * by another app through that prompt, and it shows a single dialog for the
     * whole batch.
     */
    private fun deleteAudioFiles(paths: List<String>, result: MethodChannel.Result) {
        if (pendingDelete != null) {
            result.error("delete_busy", "Another deletion is still open", null)
            return
        }
        val present = paths.filter { File(it).exists() }
        val notDeleted = mutableListOf<String>()
        val requestPaths = mutableListOf<String>()
        val requestUris = mutableListOf<Uri>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            collectMediaDeletions(present, notDeleted, requestPaths, requestUris)
        } else {
            // Before Android 11 there is no batch request: only files the app
            // owns (or the legacy storage permission covers) can be removed.
            for (path in present) {
                if (!deleteOnDisk(path)) notDeleted.add(path)
            }
        }

        if (requestUris.isEmpty()) {
            result.success(notDeleted)
            return
        }
        notDeleted.addAll(requestPaths.drop(MAX_DELETE_REQUEST))
        launchDeleteRequest(
            requested = requestPaths.take(MAX_DELETE_REQUEST),
            unchanged = notDeleted.toList(),
            uris = requestUris.take(MAX_DELETE_REQUEST),
            result = result,
        )
    }

    /**
     * Collects the files that need the user's consent.
     *
     * Files that are not in the media index are only reachable through the file
     * system, so they are removed directly or reported as still present.
     */
    @TargetApi(Build.VERSION_CODES.R)
    private fun collectMediaDeletions(
        present: List<String>,
        notDeleted: MutableList<String>,
        requestPaths: MutableList<String>,
        requestUris: MutableList<Uri>,
    ) {
        val uris = audioUrisFor(present)
        for (path in present) {
            val uri = uris[path]
            if (uri == null) {
                if (!deleteOnDisk(path)) notDeleted.add(path)
            } else if (!deleteMedia(uri)) {
                // The app does not own the item, so the user must approve it.
                requestPaths.add(path)
                requestUris.add(uri)
            }
        }
    }

    @Suppress("DEPRECATION")
    @TargetApi(Build.VERSION_CODES.R)
    private fun launchDeleteRequest(
        requested: List<String>,
        unchanged: List<String>,
        uris: List<Uri>,
        result: MethodChannel.Result,
    ) {
        val request = MediaStore.createDeleteRequest(contentResolver, uris)
        pendingDelete = PendingDelete(requested, unchanged, result)
        startIntentSenderForResult(
            request.intentSender,
            DELETE_REQUEST_CODE,
            null,
            0,
            0,
            0,
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val pending = pendingDelete
        if (requestCode != DELETE_REQUEST_CODE || pending == null) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        pendingDelete = null
        // The system finishes the deletion before it answers, so a rejection
        // leaves exactly the requested files on disk.
        val remaining = if (resultCode == Activity.RESULT_OK) {
            pending.unchanged
        } else {
            pending.unchanged + pending.requested
        }
        pending.result.success(remaining)
    }

    /**
     * MediaStore item URIs for [paths], keyed by path.
     *
     * Only indexed files can take part in a delete request. The query reads the
     * volume of every row because the synthetic `external` volume is read-only:
     * a deletion has to address the real one.
     */
    @Suppress("DEPRECATION")
    @TargetApi(Build.VERSION_CODES.R)
    private fun audioUrisFor(paths: List<String>): Map<String, Uri> {
        val uris = mutableMapOf<String, Uri>()
        if (paths.isEmpty()) return uris
        val dataColumn = MediaStore.Audio.Media.DATA
        for (chunk in paths.chunked(MAX_QUERY_ARGS)) {
            val selection = "$dataColumn IN (${chunk.joinToString(",") { "?" }})"
            contentResolver.query(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                arrayOf(
                    MediaStore.Audio.Media._ID,
                    dataColumn,
                    MediaStore.MediaColumns.VOLUME_NAME,
                ),
                selection,
                chunk.toTypedArray(),
                null,
            )?.use { cursor ->
                val idColumn = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
                val pathColumn = cursor.getColumnIndexOrThrow(dataColumn)
                val volumeColumn =
                    cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.VOLUME_NAME)
                while (cursor.moveToNext()) {
                    val path = cursor.getString(pathColumn) ?: continue
                    val volume = cursor.getString(volumeColumn)
                        ?: MediaStore.VOLUME_EXTERNAL_PRIMARY
                    val id = cursor.getLong(idColumn)
                    uris[path] = ContentUris.withAppendedId(
                        MediaStore.Audio.Media.getContentUri(volume),
                        id,
                    )
                }
            }
        }
        return uris
    }

    /** Direct delete through the media provider; false when consent is needed. */
    private fun deleteMedia(uri: Uri): Boolean = try {
        contentResolver.delete(uri, null, null) > 0
    } catch (error: SecurityException) {
        false
    }

    /** Direct delete through the file system; false when the app lacks access. */
    private fun deleteOnDisk(path: String): Boolean = try {
        File(path).delete()
    } catch (error: SecurityException) {
        false
    }

    /**
     * Enables the launcher alias of [id] and hides the rest.
     *
     * Safe while the app runs: the aliases start [LauncherActivity], so no
     * live activity belongs to the alias being disabled. DONT_KILL_APP keeps
     * the playback service alive; the launcher refreshes the icon when the
     * user leaves the app.
     */
    private fun applyIcon(id: String) {
        val target = aliasOf(id)
        val aliases = launcherAliases()
        require(target in aliases) { "Unknown app icon: $id" }
        for (alias in aliases) {
            val state = if (alias == target) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            packageManager.setComponentEnabledSetting(
                ComponentName(packageName, alias),
                state,
                PackageManager.DONT_KILL_APP,
            )
        }
    }

    /** Launcher alias that belongs to the preset [id]. */
    private fun aliasOf(id: String): String {
        val suffix = id.replace("-", "_").replaceFirstChar { it.uppercaseChar() }
        return "$packageName.MainActivity$suffix"
    }

    /**
     * Every activity alias that points at [LauncherActivity].
     *
     * MATCH_DISABLED_COMPONENTS matters: the aliases of the presets that are
     * not active are disabled, and without the flag they are left out of the
     * list, so switching back to them would fail.
     */
    @Suppress("DEPRECATION")
    private fun launcherAliases(): List<String> {
        val flags = PackageManager.GET_ACTIVITIES or
            PackageManager.MATCH_DISABLED_COMPONENTS
        val info = packageManager.getPackageInfo(packageName, flags)
        return info.activities.orEmpty()
            .map { it.name }
            .filter { it.startsWith("$packageName.MainActivity") && it != "$packageName.MainActivity" }
    }

    /**
     * Absolute paths of the audio files the media index knows about.
     *
     * Which folders count as music is decided in Dart, so the device scan and
     * its unit tests share one list of exclusions.
     */
    @Suppress("DEPRECATION")
    private fun queryAudioFiles(): List<String> {
        val projection = arrayOf(MediaStore.Audio.Media.DATA)
        val paths = mutableListOf<String>()
        contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projection,
            null,
            null,
            null,
        )?.use { cursor ->
            val dataColumn = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            while (cursor.moveToNext()) {
                val path = cursor.getString(dataColumn)
                if (!path.isNullOrEmpty()) paths.add(path)
            }
        }
        return paths.distinct()
    }

    /** One delete request waiting for the system prompt to come back. */
    private class PendingDelete(
        /** Paths included in the prompt. */
        val requested: List<String>,
        /** Paths already known to be still on disk. */
        val unchanged: List<String>,
        /** Channel answer, completed from [onActivityResult]. */
        val result: MethodChannel.Result,
    )

    private companion object {
        const val APP_ICON_CHANNEL = "com.dynamjobs.alloy/app_icon"
        const val STORAGE_CHANNEL = "com.dynamjobs.alloy/storage"
        const val MEDIA_STORE_CHANNEL = "com.dynamjobs.alloy/media_store"

        /** Kept away from the codes the Flutter plugins use. */
        const val DELETE_REQUEST_CODE = 41103

        /** Android 16 rejects prompts with more than 2000 items. */
        const val MAX_DELETE_REQUEST = 2000

        /** SQLite caps the variables of one statement. */
        const val MAX_QUERY_ARGS = 400
    }
}
