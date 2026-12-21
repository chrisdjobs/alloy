package com.dynamjobs.alloy.widget

import android.content.Context
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Shape of the widget; matches `WidgetShape.name` on the Dart side. */
internal enum class WidgetShape {
    BAR,
    SQUARE,
    COVER_EDGE,
}

/** Background of the widget; matches `WidgetBackground.name` on the Dart side. */
internal enum class WidgetBackground {
    COVER_COLOR,
    BLURRED_COVER,
    DARK,
    TRANSLUCENT,
}

/** Play button color; matches `WidgetPlayButton.name` on the Dart side. */
internal enum class WidgetPlayButton {
    WHITE,
    ACCENT,
}

/** Snapshot the Glance layout renders. */
internal data class WidgetSnapshot(
    val title: String,
    val artist: String,
    val playing: Boolean,
    val positionMs: Long,
    val durationMs: Long,
    val shape: WidgetShape,
    val background: WidgetBackground,
    val playButton: WidgetPlayButton,
    val accentArgb: Int,
    val previousNextEnabled: Boolean,
    val timeEnabled: Boolean,
    val coverEnabled: Boolean,
    val backdropColorArgb: Int?,
    val coverPath: String?,
    val backdropPath: String?,
    val coverRevision: Long,
    val trackRevision: Long,
)

/**
 * Dedicated preferences file the Flutter side mirrors into.
 *
 * Reading a small XML file synchronously is cheap enough for `provideGlance`,
 * which runs on the main thread, and keeps the Kotlin side away from the Drift
 * database the app owns.
 */
internal object AlloyWidgetPreferences {
    private const val FILE = "alloy_widget"
    private const val TITLE = "title"
    private const val ARTIST = "artist"
    private const val PLAYING = "playing"
    private const val POSITION_MS = "positionMs"
    private const val DURATION_MS = "durationMs"
    private const val SHAPE = "shape"
    private const val BACKGROUND = "background"
    private const val PLAY_BUTTON = "playButton"
    private const val ACCENT_ARGB = "accentArgb"
    private const val COVER_ENABLED = "coverEnabled"
    private const val PREVIOUS_NEXT_ENABLED = "previousNextEnabled"
    private const val TIME_ENABLED = "timeEnabled"
    private const val BACKDROP_COLOR_ARGB = "backdropColorArgb"
    private const val COVER_PATH = "coverPath"
    private const val BACKDROP_PATH = "backdropPath"
    private const val COVER_REVISION = "coverRevision"
    private const val TRACK_REVISION = "trackRevision"

    /** File holding the current track's encoded cover. */
    const val COVER_FILE = "alloy_widget_cover.jpg"

    /** File holding the current track's pre-blurred backdrop. */
    const val BACKDROP_FILE = "alloy_widget_backdrop.jpg"

    private val defaultAccent = 0xFFFFB300.toInt()

    /** Mirrors one playback snapshot; unknown durations keep the placeholder. */
    fun writePlayback(context: Context, payload: Map<*, *>) {
        val prefs = preferences(context)
        val title = payload["title"] as? String ?: ""
        val editor = prefs.edit()
            .putString(TITLE, title)
            .putString(ARTIST, payload["artist"] as? String ?: "")
            .putBoolean(PLAYING, payload["playing"] as? Boolean ?: false)
            .putLong(POSITION_MS, (payload["positionMs"] as? Number)?.toLong() ?: 0L)
            .putLong(DURATION_MS, (payload["durationMs"] as? Number)?.toLong() ?: -1L)
        // The widget alternates between two identical marquee layouts when
        // the title changes so the scrolling title restarts from the start.
        if (title != (prefs.getString(TITLE, "") ?: "")) {
            editor.putLong(TRACK_REVISION, prefs.getLong(TRACK_REVISION, 0L) + 1)
        }
        editor.apply()
    }

    /** Mirrors the appearance options. */
    fun writeAppearance(context: Context, payload: Map<*, *>) {
        preferences(context).edit()
            .putString(SHAPE, payload["shape"] as? String)
            .putString(BACKGROUND, payload["background"] as? String)
            .putString(PLAY_BUTTON, payload["playButton"] as? String)
            .putInt(
                ACCENT_ARGB,
                (payload["accentArgb"] as? Number)?.toInt() ?: defaultAccent,
            )
            .putBoolean(COVER_ENABLED, payload["coverEnabled"] as? Boolean ?: true)
            .putBoolean(
                PREVIOUS_NEXT_ENABLED,
                payload["previousNextEnabled"] as? Boolean ?: true,
            )
            .putBoolean(TIME_ENABLED, payload["timeEnabled"] as? Boolean ?: false)
            .apply()
    }

    /**
     * Stores the current track's encoded cover and blurred backdrop, or clears
     * them when the payload carries no cover.
     *
     * The widget renders bitmaps in the app process, so the files let a later
     * `provideGlance` (after a reboot or launcher refresh) redraw the same
     * cover without Dart having to mirror it again.
     */
    suspend fun writeCover(context: Context, payload: Map<*, *>) {
        val cover = payload["cover"] as? ByteArray
        val backdrop = payload["backdrop"] as? ByteArray
        val color = (payload["backdropColorArgb"] as? Number)?.toInt()
        val hasCover = cover != null && cover.isNotEmpty()
        val hasBackdrop = backdrop != null && backdrop.isNotEmpty()
        val dir = context.filesDir
        val coverFile = File(dir, COVER_FILE)
        val backdropFile = File(dir, BACKDROP_FILE)

        withContext(Dispatchers.IO) {
            if (hasCover) {
                writeAtomically(coverFile, cover)
                if (hasBackdrop) writeAtomically(backdropFile, backdrop) else backdropFile.delete()
            } else {
                coverFile.delete()
                backdropFile.delete()
            }
        }

        val prefs = preferences(context)
        val revision = prefs.getLong(COVER_REVISION, 0L) + 1
        val editor = prefs.edit().putLong(COVER_REVISION, revision)
        if (hasCover) {
            editor.putString(COVER_PATH, coverFile.absolutePath)
            if (hasBackdrop) {
                editor.putString(BACKDROP_PATH, backdropFile.absolutePath)
            } else {
                editor.remove(BACKDROP_PATH)
            }
            if (color != null) {
                editor.putInt(BACKDROP_COLOR_ARGB, color)
            } else {
                editor.remove(BACKDROP_COLOR_ARGB)
            }
        } else {
            editor.remove(COVER_PATH)
                .remove(BACKDROP_PATH)
                .remove(BACKDROP_COLOR_ARGB)
        }
        editor.apply()
    }

    /** Reads what the widget shows right now. */
    fun read(context: Context): WidgetSnapshot {
        val prefs = preferences(context)
        return WidgetSnapshot(
            title = prefs.getString(TITLE, "") ?: "",
            artist = prefs.getString(ARTIST, "") ?: "",
            playing = prefs.getBoolean(PLAYING, false),
            positionMs = prefs.getLong(POSITION_MS, 0L),
            durationMs = prefs.getLong(DURATION_MS, -1L),
            shape = when (prefs.getString(SHAPE, null)) {
                "bar" -> WidgetShape.BAR
                "coverEdge" -> WidgetShape.COVER_EDGE
                else -> WidgetShape.SQUARE
            },
            background = when (prefs.getString(BACKGROUND, null)) {
                "blurredCover" -> WidgetBackground.BLURRED_COVER
                "dark" -> WidgetBackground.DARK
                "translucent" -> WidgetBackground.TRANSLUCENT
                else -> WidgetBackground.COVER_COLOR
            },
            playButton = when (prefs.getString(PLAY_BUTTON, null)) {
                "white" -> WidgetPlayButton.WHITE
                else -> WidgetPlayButton.ACCENT
            },
            accentArgb = prefs.getInt(ACCENT_ARGB, defaultAccent),
            previousNextEnabled = prefs.getBoolean(PREVIOUS_NEXT_ENABLED, true),
            timeEnabled = prefs.getBoolean(TIME_ENABLED, false),
            coverEnabled = prefs.getBoolean(COVER_ENABLED, true),
            backdropColorArgb = if (prefs.contains(BACKDROP_COLOR_ARGB)) {
                prefs.getInt(BACKDROP_COLOR_ARGB, 0)
            } else {
                null
            },
            coverPath = prefs.getString(COVER_PATH, null),
            backdropPath = prefs.getString(BACKDROP_PATH, null),
            coverRevision = prefs.getLong(COVER_REVISION, 0L),
            trackRevision = prefs.getLong(TRACK_REVISION, 0L),
        )
    }

    private fun writeAtomically(target: File, bytes: ByteArray) {
        val temp = File(target.parentFile, "${target.name}.tmp")
        temp.writeBytes(bytes)
        if (!temp.renameTo(target)) {
            target.writeBytes(bytes)
            temp.delete()
        }
    }

    private fun preferences(context: Context) =
        context.applicationContext.getSharedPreferences(FILE, Context.MODE_PRIVATE)
}
