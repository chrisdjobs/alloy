package com.dynamjobs.alloy.widget

import android.content.Context

/** Shape of the widget; matches `WidgetShape.name` on the Dart side. */
internal enum class WidgetShape {
    BAR,
    SQUARE,
    COVER_EDGE,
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
    val playButton: WidgetPlayButton,
    val accentArgb: Int,
    val previousNextEnabled: Boolean,
    val timeEnabled: Boolean,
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

    private val defaultAccent = 0xFFFFB300.toInt()

    /** Mirrors one playback snapshot; unknown durations keep the placeholder. */
    fun writePlayback(context: Context, payload: Map<*, *>) {
        preferences(context).edit()
            .putString(TITLE, payload["title"] as? String ?: "")
            .putString(ARTIST, payload["artist"] as? String ?: "")
            .putBoolean(PLAYING, payload["playing"] as? Boolean ?: false)
            .putLong(POSITION_MS, (payload["positionMs"] as? Number)?.toLong() ?: 0L)
            .putLong(DURATION_MS, (payload["durationMs"] as? Number)?.toLong() ?: -1L)
            .apply()
    }

    /** Mirrors the appearance options; the background waits for Phase 2. */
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
            playButton = when (prefs.getString(PLAY_BUTTON, null)) {
                "white" -> WidgetPlayButton.WHITE
                else -> WidgetPlayButton.ACCENT
            },
            accentArgb = prefs.getInt(ACCENT_ARGB, defaultAccent),
            previousNextEnabled = prefs.getBoolean(PREVIOUS_NEXT_ENABLED, true),
            timeEnabled = prefs.getBoolean(TIME_ENABLED, false),
        )
    }

    private fun preferences(context: Context) =
        context.applicationContext.getSharedPreferences(FILE, Context.MODE_PRIVATE)
}
