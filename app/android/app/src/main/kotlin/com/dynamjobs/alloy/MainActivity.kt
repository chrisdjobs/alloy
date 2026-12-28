package com.dynamjobs.alloy

import android.annotation.TargetApi
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.StatFs
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import android.webkit.MimeTypeMap
import android.widget.Toast
import androidx.core.content.FileProvider
import com.dynamjobs.alloy.widget.registerHomeWidgetChannel
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ConcurrentHashMap

class MainActivity : AudioServiceActivity() {
    /** Deletion waiting for the user's answer to the system prompt. */
    private var pendingDelete: PendingDelete? = null

    /** Session encoding the share card into an MP4, when one is running. */
    private var shareVideoEncoder: ShareVideoEncoder? = null

    /** Folder pick waiting for the system picker to come back. */
    private var pendingFolderPick: MethodChannel.Result? = null

    /** Receives audio files other apps open with Alloy. */
    private var externalAudio: ExternalAudioChannel? = null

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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RINGTONE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setRingtone" -> {
                        val path = call.argument<String>("path")
                        val title = call.argument<String>("title")
                        if (path == null || title == null) {
                            result.error("invalid", "Missing ringtone path or title", null)
                        } else {
                            setRingtone(path, title, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TOAST_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showToast" -> {
                        val message = call.argument<String>("message")
                        if (message == null) {
                            result.error("invalid", "Missing toast message", null)
                        } else {
                            Toast.makeText(this, message, Toast.LENGTH_SHORT).show()
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        registerHomeWidgetChannel(flutterEngine, applicationContext)
        registerYoutubeAudioChannel(flutterEngine, applicationContext)
        externalAudio = registerExternalAudioChannel(flutterEngine, applicationContext).also {
            // A file in the launch intent waits for Dart; clearing it keeps a
            // later activity recreation from opening the same file again.
            if (it.open(intent)) intent.data = null
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_ROUTE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listOutputs" -> {
                        try {
                            result.success(audioOutputs())
                        } catch (error: Exception) {
                            result.error("audio_route", error.message, null)
                        }
                    }
                    "openSoundSettings" -> result.success(openSoundSettings())
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canInstallPackages" -> result.success(canInstallPackages())
                    "openInstallSettings" -> {
                        try {
                            openInstallSettings()
                            result.success(null)
                        } catch (error: ActivityNotFoundException) {
                            result.error("settings", "No screen grants installs", error)
                        }
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("invalid", "Missing APK path", null)
                        } else {
                            try {
                                installApk(path)
                                result.success(null)
                            } catch (error: Exception) {
                                result.error("install", error.message, error)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WAVEFORM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "extractWaveform" -> {
                        val filePath = call.argument<String>("filePath")
                        val sampleCount = call.argument<Int>("sampleCount") ?: 240
                        val requestId = call.argument<String>("requestId")
                        if (filePath == null || requestId == null) {
                            result.error("invalid", "Missing file path or request id", null)
                            return@setMethodCallHandler
                        }
                        activeWaveforms.add(requestId)
                        // The decode runs off the platform thread; the codec
                        // writes no file and the peaks come back as a handful
                        // of doubles.
                        Thread {
                            try {
                                val peaks = WaveformDecoder.peaks(filePath, sampleCount) {
                                    cancelledWaveforms.contains(requestId)
                                }
                                runOnUiThread { result.success(peaks) }
                            } catch (error: Exception) {
                                runOnUiThread {
                                    result.error("waveform", error.message, null)
                                }
                            } finally {
                                activeWaveforms.remove(requestId)
                                cancelledWaveforms.remove(requestId)
                            }
                        }.start()
                    }
                    "cancelWaveform" -> {
                        val requestId = call.argument<String>("requestId")
                        if (requestId == null) {
                            result.error("invalid", "Missing request id", null)
                        } else {
                            if (activeWaveforms.contains(requestId)) {
                                cancelledWaveforms.add(requestId)
                            }
                            result.success(null)
                        }
                    }
                    "decodePcm" -> {
                        val input = call.argument<ByteArray>("inputData")
                        val formatHint = call.argument<String>("formatHint") ?: "mp3"
                        val sampleRate = call.argument<Int>("sampleRate") ?: 44100
                        val channels = call.argument<Int>("channels") ?: 2
                        if (input == null) {
                            result.error("invalid", "Missing audio data", null)
                        } else {
                            Thread {
                                try {
                                    val pcm = WaveformDecoder.decodePcm(
                                        input,
                                        formatHint,
                                        sampleRate,
                                        channels,
                                        cacheDir,
                                    )
                                    runOnUiThread { result.success(pcm) }
                                } catch (error: Exception) {
                                    runOnUiThread {
                                        result.error("decode", error.message, null)
                                    }
                                }
                            }.start()
                        }
                    }
                    "encodeM4a" -> {
                        val pcm = call.argument<ByteArray>("pcm")
                        val sampleRate = call.argument<Int>("sampleRate") ?: 44100
                        val channels = call.argument<Int>("channels") ?: 2
                        val bitrate = call.argument<Int>("bitrate") ?: 192000
                        if (pcm == null) {
                            result.error("invalid", "Missing PCM data", null)
                        } else {
                            // Encoding a 30 s segment takes long enough that it
                            // must stay off the platform thread.
                            Thread {
                                try {
                                    val m4a = M4aEncoder.encode(
                                        pcm,
                                        sampleRate,
                                        channels,
                                        bitrate,
                                        cacheDir,
                                    )
                                    runOnUiThread { result.success(m4a) }
                                } catch (error: Exception) {
                                    runOnUiThread {
                                        result.error("encode", error.message, null)
                                    }
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VIDEO_ENCODER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val path = call.argument<String>("path")
                        val width = call.argument<Int>("width") ?: 0
                        val height = call.argument<Int>("height") ?: 0
                        val fps = call.argument<Int>("fps") ?: 0
                        val videoBitrate = call.argument<Int>("videoBitrate") ?: 0
                        val audioBitrate = call.argument<Int>("audioBitrate") ?: 0
                        val sampleRate = call.argument<Int>("sampleRate") ?: 0
                        val audioChannels = call.argument<Int>("audioChannels") ?: 0
                        val pcm = call.argument<ByteArray>("pcm")
                        if (path == null || pcm == null) {
                            result.error("invalid", "Missing video encoder arguments", null)
                        } else {
                            shareVideoEncoder?.cancel()
                            val encoder = ShareVideoEncoder(
                                width = width,
                                height = height,
                                fps = fps,
                                videoBitrate = videoBitrate,
                                audioBitrate = audioBitrate,
                                sampleRate = sampleRate,
                                audioChannels = audioChannels,
                                pcm = pcm,
                                outputPath = path,
                            )
                            shareVideoEncoder = encoder
                            encoder.start { error ->
                                if (error == null) {
                                    result.success(null)
                                } else {
                                    shareVideoEncoder = null
                                    result.error("video_encoder", error.message, null)
                                }
                            }
                        }
                    }
                    "appendFrame" -> {
                        val encoder = shareVideoEncoder
                        val rgba = call.argument<ByteArray>("rgba")
                        val repeatCount = call.argument<Int>("repeatCount") ?: 1
                        if (encoder == null || rgba == null) {
                            result.error("invalid", "No active video encoder", null)
                        } else {
                            // The session queues the frame on its worker; the
                            // platform thread never waits on a codec buffer.
                            encoder.appendFrame(rgba, repeatCount) { error ->
                                if (error == null) {
                                    result.success(null)
                                } else {
                                    shareVideoEncoder = null
                                    result.error("video_encoder", error.message, null)
                                }
                            }
                        }
                    }
                    "finish" -> {
                        val encoder = shareVideoEncoder
                        if (encoder == null) {
                            result.error("invalid", "No active video encoder", null)
                        } else {
                            encoder.finish { error ->
                                shareVideoEncoder = null
                                if (error == null) {
                                    result.success(null)
                                } else {
                                    result.error("video_encoder", error.message, null)
                                }
                            }
                        }
                    }
                    "cancel" -> {
                        shareVideoEncoder?.cancel()
                        shareVideoEncoder = null
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOAD_FOLDER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFolder" -> pickDownloadFolder(result)
                    "saveBytes" -> {
                        val folder = call.argument<String>("folder")
                        val fileName = call.argument<String>("fileName")
                        val bytes = call.argument<ByteArray>("bytes")
                        if (folder == null || fileName == null || bytes == null) {
                            result.error("invalid", "Missing folder, file name or bytes", null)
                        } else {
                            saveDownloadedFile(folder, fileName, bytes, result)
                        }
                    }
                    "loadPersistedFolder" -> result.success(storedDownloadFolder())
                    "persistFolder" -> {
                        val folder = call.argument<String>("folder")
                        if (folder == null) {
                            result.error("invalid", "Missing folder", null)
                        } else {
                            storeDownloadFolder(folder)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Whether Android lets this app ask to install packages. */
    private fun canInstallPackages(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            packageManager.canRequestPackageInstalls()

    /** Opens the system screen that grants installs from this app. */
    private fun openInstallSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            )
        } else {
            Intent(Settings.ACTION_SECURITY_SETTINGS)
        }
        startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    /**
     * Outputs Android reports as connected, with the one media should use.
     *
     * There is no public API for the active media route, so the output with the
     * highest routing priority is marked as active: Bluetooth and USB push the
     * builtin speaker aside, and the speaker is the fallback.
     */
    private fun audioOutputs(): List<Map<String, Any>> {
        val manager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val devices = manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
            .filter { it.type != AudioDeviceInfo.TYPE_REMOTE_SUBMIX }
        val active = devices.maxByOrNull { outputPriority(it.type) }
        return devices.map { device ->
            mapOf(
                "id" to "${device.type}:${device.productName}",
                "name" to outputName(device),
                "type" to outputType(device.type),
                "active" to (device === active),
            )
        }
    }

    /** Name of an output; empty when its kind is enough for the UI. */
    private fun outputName(device: AudioDeviceInfo): String {
        if (device.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER) return ""
        return device.productName.toString()
    }

    /** Routing priority of an output; the highest one carries the media. */
    private fun outputPriority(type: Int): Int = when (type) {
        AudioDeviceInfo.TYPE_BLE_HEADSET,
        AudioDeviceInfo.TYPE_BLE_SPEAKER,
        AudioDeviceInfo.TYPE_BLE_BROADCAST -> 90
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP -> 80
        AudioDeviceInfo.TYPE_USB_HEADSET,
        AudioDeviceInfo.TYPE_USB_DEVICE -> 70
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES -> 60
        AudioDeviceInfo.TYPE_HDMI,
        AudioDeviceInfo.TYPE_HDMI_ARC,
        AudioDeviceInfo.TYPE_HDMI_EARC -> 50
        AudioDeviceInfo.TYPE_DOCK -> 40
        AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> 10
        else -> 0
    }

    /** Kind of device understood by the Dart side. */
    private fun outputType(type: Int): String = when (type) {
        AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> "speaker"
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES -> "headphones"
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
        AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
        AudioDeviceInfo.TYPE_BLE_HEADSET,
        AudioDeviceInfo.TYPE_BLE_SPEAKER,
        AudioDeviceInfo.TYPE_BLE_BROADCAST -> "bluetooth"
        AudioDeviceInfo.TYPE_USB_DEVICE,
        AudioDeviceInfo.TYPE_USB_HEADSET,
        AudioDeviceInfo.TYPE_USB_ACCESSORY -> "usb"
        else -> "other"
    }

    /**
     * Opens the system screen where the sound output is chosen.
     *
     * Android keeps the media route to itself, so the app hands the user to
     * the screen that owns it. The Bluetooth list is the fallback when a device
     * has no sound settings screen.
     */
    private fun openSoundSettings(): Boolean {
        val actions = listOf(
            Settings.ACTION_SOUND_SETTINGS,
            Settings.ACTION_BLUETOOTH_SETTINGS,
            Settings.ACTION_SETTINGS,
        )
        for (action in actions) {
            try {
                startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (error: ActivityNotFoundException) {
                // Try the next system screen.
            }
        }
        return false
    }

    /**
     * Hands the APK at [path] to the system package installer.
     *
     * The download lives in the app cache, and Android 7+ rejects file:// URIs,
     * so it travels as a content URI through the FileProvider declared only in
     * the web flavor's manifest. The store flavor never reaches this code: its
     * Dart code has no updater without UPDATER_ENABLED=true.
     */
    private fun installApk(path: String) {
        val file = File(path)
        require(file.isFile) { "Missing APK: $path" }
        require(canInstallPackages()) { "Installing unknown apps is off" }
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, "application/vnd.android.package-archive")
            .addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_ACTIVITY_NEW_TASK,
            )
        startActivity(intent)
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
        if (requestCode == FOLDER_PICK_REQUEST_CODE) {
            val pick = pendingFolderPick
            pendingFolderPick = null
            super.onActivityResult(requestCode, resultCode, data)
            if (pick != null) finishFolderPick(resultCode, data, pick)
            return
        }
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
     * Opens the system folder picker for the custom downloads folder.
     *
     * The storage access framework returns a tree URI the app can write into
     * without any storage permission, so folders on a removable SD card work
     * too. Taking a persistable grant keeps the access across restarts.
     */
    private fun pickDownloadFolder(result: MethodChannel.Result) {
        if (pendingFolderPick != null) {
            result.error("pick_busy", "Another folder picker is already open", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                Intent.FLAG_GRANT_PREFIX_URI_PERMISSION,
        )
        try {
            pendingFolderPick = result
            startActivityForResult(intent, FOLDER_PICK_REQUEST_CODE)
        } catch (error: ActivityNotFoundException) {
            pendingFolderPick = null
            result.error("no_picker", "No folder picker is available", error)
        }
    }

    /** Answers the folder pick with the chosen tree URI, or null on cancel. */
    private fun finishFolderPick(resultCode: Int, data: Intent?, result: MethodChannel.Result) {
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            result.success(null)
            return
        }
        try {
            keepDownloadFolderAccess(uri, data?.flags ?: 0)
            storeDownloadFolder(uri.toString())
            result.success(uri.toString())
        } catch (error: Exception) {
            result.error("download_folder", error.message, null)
        }
    }

    /**
     * Keeps write access to the picked folder after the app restarts.
     *
     * Before Android 5 the framework has no persistable grants, so the URI
     * only lasts for the current session.
     */
    private fun keepDownloadFolderAccess(uri: Uri, grantedFlags: Int) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return
        val modeFlags = grantedFlags and (
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
        val flags = if (modeFlags != 0) {
            modeFlags
        } else {
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        }
        try {
            contentResolver.takePersistableUriPermission(uri, flags)
        } catch (error: SecurityException) {
            // A provider without persistable grants still works for this run.
        }
    }

    /** Writes [bytes] into the picked folder on a worker thread. */
    private fun saveDownloadedFile(
        folder: String,
        fileName: String,
        bytes: ByteArray,
        result: MethodChannel.Result,
    ) {
        Thread {
            try {
                val saved = saveDownloadBytes(folder, fileName, bytes)
                runOnUiThread { result.success(saved) }
            } catch (error: Exception) {
                runOnUiThread { result.error("download_folder", error.message, null) }
            }
        }.start()
    }

    /**
     * Writes [bytes] into [folder], creating the `/`-separated subfolders of
     * [fileName], and returns the document URI of the saved file.
     *
     * The folder is a tree URI granted by the storage access framework, so a
     * removable SD card works without any storage permission.
     */
    private fun saveDownloadBytes(folder: String, fileName: String, bytes: ByteArray): String {
        val treeUri = Uri.parse(folder)
        require(treeUri.scheme == "content") { "Not a content folder: $folder" }
        val segments = fileName.split('/').map { it.trim() }.filter { it.isNotEmpty() }
        require(segments.isNotEmpty()) { "Missing file name" }
        var parentId = DocumentsContract.getTreeDocumentId(treeUri)
        for (segment in segments.dropLast(1)) {
            parentId = ensureChildDirectory(treeUri, parentId, segment)
        }
        val name = segments.last()
        val fileUri = createChildFile(treeUri, parentId, name)
        val output = contentResolver.openOutputStream(fileUri)
            ?: error("Could not open $name in the chosen folder for writing")
        output.use { it.write(bytes) }
        return fileUri.toString()
    }

    /** Document id of the directory named [name] under [parentId], created when missing. */
    private fun ensureChildDirectory(treeUri: Uri, parentId: String, name: String): String {
        val existing = findChild(treeUri, parentId, name, directory = true)
        if (existing != null) return DocumentsContract.getDocumentId(existing)
        val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, parentId)
        val created = DocumentsContract.createDocument(
            contentResolver,
            parentUri,
            DocumentsContract.Document.MIME_TYPE_DIR,
            name,
        ) ?: error("Could not create the folder $name")
        return DocumentsContract.getDocumentId(created)
    }

    /** Document URI of the file [name] under [parentId]; replaces an older copy. */
    private fun createChildFile(treeUri: Uri, parentId: String, name: String): Uri {
        val existing = findChild(treeUri, parentId, name, directory = false)
        if (existing != null) {
            try {
                contentResolver.delete(existing, null, null)
            } catch (error: Exception) {
                // A provider that refuses the delete still takes the new file
                // next to the old one under a free name.
            }
        }
        val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, parentId)
        return DocumentsContract.createDocument(
            contentResolver,
            parentUri,
            downloadMimeType(name),
            name,
        ) ?: error("Could not create $name in the chosen folder")
    }

    /** Direct child of [parentId] called [name], with its directory kind matched. */
    private fun findChild(
        treeUri: Uri,
        parentId: String,
        name: String,
        directory: Boolean,
    ): Uri? {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentId)
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
        contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            val idColumn = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            )
            val nameColumn = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            )
            val mimeColumn = cursor.getColumnIndexOrThrow(
                DocumentsContract.Document.COLUMN_MIME_TYPE,
            )
            while (cursor.moveToNext()) {
                val childName = cursor.getString(nameColumn) ?: continue
                if (childName != name) continue
                val isDirectory =
                    cursor.getString(mimeColumn) == DocumentsContract.Document.MIME_TYPE_DIR
                if (isDirectory != directory) continue
                val childId = cursor.getString(idColumn) ?: continue
                return DocumentsContract.buildDocumentUriUsingTree(treeUri, childId)
            }
        }
        return null
    }

    /** MIME type for a downloaded file, guessed from its extension. */
    private fun downloadMimeType(name: String): String {
        val extension = name.substringAfterLast('.', "").lowercase()
        if (extension.isEmpty()) return "application/octet-stream"
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)
            ?: "application/octet-stream"
    }

    /** Folder URI remembered between launches, or null when none was saved. */
    private fun storedDownloadFolder(): String? =
        getSharedPreferences(FOLDER_PREFS, MODE_PRIVATE)
            .getString(FOLDER_KEY, null)
            ?.takeIf { it.isNotEmpty() }

    /** Remembers [folder] for the next launch; an empty value forgets it. */
    private fun storeDownloadFolder(folder: String) {
        val editor = getSharedPreferences(FOLDER_PREFS, MODE_PRIVATE).edit()
        if (folder.isEmpty()) editor.remove(FOLDER_KEY) else editor.putString(FOLDER_KEY, folder)
        editor.apply()
    }

    /**
     * Copies the audio at [path] into the shared Ringtones folder and makes it
     * the default ringtone.
     *
     * Only Android 10+ is covered: scoped storage lets the app publish the
     * copy without the legacy storage permission. The copy and the settings
     * write run off the platform thread, so a large track does not stall the
     * UI while the file is duplicated.
     */
    private fun setRingtone(path: String, title: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(RINGTONE_UNSUPPORTED)
            return
        }
        if (!Settings.System.canWrite(this)) {
            try {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_WRITE_SETTINGS,
                        Uri.parse("package:$packageName"),
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                result.success(RINGTONE_PERMISSION_REQUIRED)
            } catch (error: ActivityNotFoundException) {
                result.error("ringtone", "No screen grants the settings capability", error)
            }
            return
        }
        Thread {
            try {
                publishRingtone(path, title)
                runOnUiThread { result.success(RINGTONE_APPLIED) }
            } catch (error: Exception) {
                runOnUiThread { result.error("ringtone", error.message, null) }
            }
        }.start()
    }

    /**
     * Publishes [path] as the default ringtone.
     *
     * The media index marks whatever lives in the Ringtones folder as a
     * ringtone, so `is_ringtone` is left alone: it is a derived, read-only
     * column. The previous copy of the same track is replaced so repeated taps
     * do not pile files up in the folder.
     */
    @TargetApi(Build.VERSION_CODES.Q)
    private fun publishRingtone(path: String, title: String) {
        val source = File(path)
        require(source.isFile) { "Missing audio file: $path" }
        val extension = source.extension.ifEmpty { "mp3" }
        val displayName = "${safeRingtoneName(title)}.$extension"
        val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        removeOwnRingtone(collection, displayName)

        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(MediaStore.MediaColumns.TITLE, title)
            put(MediaStore.MediaColumns.MIME_TYPE, ringtoneMimeType(extension))
            put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_RINGTONES)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(collection, values)
            ?: error("The media index rejected the ringtone copy")
        try {
            contentResolver.openOutputStream(uri)?.use { output ->
                source.inputStream().use { input -> input.copyTo(output) }
            } ?: error("Could not open the ringtone copy for writing")
            val published = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            contentResolver.update(uri, published, null, null)
        } catch (error: Exception) {
            // A pending row that never finished would show up as a broken
            // ringtone, so the copy is rolled back before reporting the error.
            contentResolver.delete(uri, null, null)
            throw error
        }
        RingtoneManager.setActualDefaultRingtoneUri(
            this,
            RingtoneManager.TYPE_RINGTONE,
            uri,
        )
    }

    /** Deletes the copies this app published under [displayName]. */
    @TargetApi(Build.VERSION_CODES.Q)
    private fun removeOwnRingtone(collection: Uri, displayName: String) {
        val selection = "${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND " +
            "${MediaStore.MediaColumns.OWNER_PACKAGE_NAME} = ?"
        contentResolver.query(
            collection,
            arrayOf(MediaStore.MediaColumns._ID),
            selection,
            arrayOf(displayName, packageName),
            null,
        )?.use { cursor ->
            val idColumn = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
            while (cursor.moveToNext()) {
                val uri = ContentUris.withAppendedId(collection, cursor.getLong(idColumn))
                contentResolver.delete(uri, null, null)
            }
        }
    }

    /** Filesystem-safe name for the copy; the system picker shows the title. */
    private fun safeRingtoneName(title: String): String {
        val safe = title
            .map { if (it.isISOControl() || it in "/\\:*?\"<>|") ' ' else it }
            .joinToString("")
            .replace(Regex("\\s+"), " ")
            .trim()
            .trim('.')
        return safe.take(60).ifEmpty { "Alloy ringtone" }
    }

    /** MIME type of the copy, guessed from the source extension. */
    private fun ringtoneMimeType(extension: String): String =
        MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension.lowercase())
            ?: "audio/mpeg"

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

    /** Receives a file another app opens with Alloy while the task is alive. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (externalAudio?.open(intent) == true) intent.data = null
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

    /** Waveform requests whose decode is running right now. */
    private val activeWaveforms = ConcurrentHashMap.newKeySet<String>()

    /** Waveform requests the listener skipped; polled by the decoder. */
    private val cancelledWaveforms = ConcurrentHashMap.newKeySet<String>()

    private companion object {
        const val APP_ICON_CHANNEL = "com.dynamjobs.alloy/app_icon"
        const val STORAGE_CHANNEL = "com.dynamjobs.alloy/storage"
        const val MEDIA_STORE_CHANNEL = "com.dynamjobs.alloy/media_store"
        const val RINGTONE_CHANNEL = "com.dynamjobs.alloy/ringtone"
        const val TOAST_CHANNEL = "com.dynamjobs.alloy/toast"
        const val AUDIO_ROUTE_CHANNEL = "com.dynamjobs.alloy/audio_route"
        const val UPDATER_CHANNEL = "com.dynamjobs.alloy/updater"
        const val WAVEFORM_CHANNEL = "com.dynamjobs.alloy/waveform"
        const val VIDEO_ENCODER_CHANNEL = "com.dynamjobs.alloy/video_encoder"
        const val DOWNLOAD_FOLDER_CHANNEL = "com.dynamjobs.alloy/download_folder"

        /** Channel answers of the ringtone request. */
        const val RINGTONE_APPLIED = "applied"
        const val RINGTONE_PERMISSION_REQUIRED = "permissionRequired"
        const val RINGTONE_UNSUPPORTED = "unsupported"

        /** Kept away from the codes the Flutter plugins use. */
        const val DELETE_REQUEST_CODE = 41103
        const val FOLDER_PICK_REQUEST_CODE = 41104

        /** Where the picked downloads folder URI is remembered. */
        const val FOLDER_PREFS = "download_folder"
        const val FOLDER_KEY = "tree_uri"

        /** Android 16 rejects prompts with more than 2000 items. */
        const val MAX_DELETE_REQUEST = 2000

        /** SQLite caps the variables of one statement. */
        const val MAX_QUERY_ARGS = 400
    }
}
