package com.dynamjobs.alloy.widget

import androidx.core.graphics.ColorUtils

/** Colors derived from the resolved accent, play-button and background. */
internal data class WidgetColors(
    val title: Int,
    val secondary: Int,
    val playButtonBackground: Int,
    val playButtonIcon: Int,
)

/** Colors of the widget; mirrors `AppColors` so the widget matches the app. */
internal const val COLOR_BACKGROUND = 0xFF1A1A1A.toInt()
internal const val COLOR_TRANSLUCENT = 0x991A1A1A.toInt()
internal const val COLOR_BLUR_SCRIM = 0x73000000.toInt()
internal const val COLOR_TEXT_PRIMARY = 0xFFF4F1EA.toInt()
internal const val COLOR_TEXT_SECONDARY = 0xFFA8A29A.toInt()
internal const val COLOR_ON_ACCENT = 0xFF0D0D0D.toInt()
internal const val COLOR_WHITE = 0xFFFFFFFF.toInt()

/** Alpha of the veil laid over a full-bleed cover background. */
internal const val COVER_VEIL_ALPHA = 0x99

/** Card fill behind the content for the chosen background style. */
internal fun backgroundColor(snapshot: WidgetSnapshot): Int {
    return when (snapshot.background) {
        // The darkened dominant color arrives from the artwork pipeline, so
        // the text keeps the contrast it was derived for.
        WidgetBackground.COVER_COLOR ->
            snapshot.backdropColorArgb ?: COLOR_BACKGROUND
        WidgetBackground.BLURRED_COVER -> COLOR_BACKGROUND
        WidgetBackground.DARK -> COLOR_BACKGROUND
        // Lets the wallpaper show through the dark card.
        WidgetBackground.TRANSLUCENT -> COLOR_TRANSLUCENT
    }
}

/**
 * Translucent veil laid over the sharp cover background.
 *
 * It reuses the darkened cover color the artwork pipeline derived for text
 * contrast, so the artwork stays visible while the white text keeps its
 * contrast.
 */
internal fun coverVeilColor(snapshot: WidgetSnapshot): Int {
    val base = snapshot.backdropColorArgb ?: COLOR_BACKGROUND
    return (base and 0x00FFFFFF) or (COVER_VEIL_ALPHA shl 24)
}

/** Colors derived from the resolved accent and play-button choice. */
internal fun colorsFor(snapshot: WidgetSnapshot): WidgetColors {
    val background = when (snapshot.playButton) {
        WidgetPlayButton.WHITE -> COLOR_WHITE
        WidgetPlayButton.ACCENT -> snapshot.accentArgb
    }
    return WidgetColors(
        title = COLOR_TEXT_PRIMARY,
        secondary = COLOR_TEXT_SECONDARY,
        playButtonBackground = background,
        playButtonIcon = onColor(background),
    )
}

/**
 * Icon color readable on [argb]; mirrors `AppTheme.dark`'s `onPrimary` rule
 * so a light or dark cover-derived accent keeps the glyph visible.
 */
private fun onColor(argb: Int): Int {
    val luminance = ColorUtils.calculateLuminance(argb)
    val isLight = (luminance + 0.05) * (luminance + 0.05) > 0.05 * 1.05
    return if (isLight) COLOR_ON_ACCENT else COLOR_TEXT_PRIMARY
}

/** Elapsed or total time as "m:ss", "h:mm:ss" past an hour, or placeholder. */
internal fun formatMillis(ms: Long): String {
    if (ms < 0) return "--:--"
    val totalSeconds = ms / 1000
    val hours = totalSeconds / 3600
    val minutes = (totalSeconds % 3600) / 60
    val seconds = totalSeconds % 60
    val secondsText = seconds.toString().padStart(2, '0')
    return if (hours == 0L) {
        "$minutes:$secondsText"
    } else {
        "$hours:${minutes.toString().padStart(2, '0')}:$secondsText"
    }
}
