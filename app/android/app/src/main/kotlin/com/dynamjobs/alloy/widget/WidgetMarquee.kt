package com.dynamjobs.alloy.widget

import android.content.Context
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.util.TypedValue
import android.widget.RemoteViews
import androidx.annotation.RequiresApi
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceModifier
import androidx.glance.LocalContext
import androidx.glance.appwidget.AndroidRemoteViews
import androidx.glance.layout.fillMaxWidth
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.dynamjobs.alloy.R

/**
 * Title that scrolls sideways in a seamless loop when it does not fit while
 * playing, mirroring the app's `MarqueeText`.
 *
 * Glance cannot run the app's marquee, so the scrolling title is a small
 * `RemoteViews` dropped into the composition: a `ViewFlipper` alternates two
 * identical pages whose width is the title plus the gap, sliding the next
 * copy in from the right as the current one leaves to the left. The same slow
 * constant speed and two-second hold between slides apply.
 *
 * The flipper flips on its own only while attached and visible; updates with
 * the same layout id reapply their actions to the existing view, keeping the
 * running phase. Changing layout id makes the host inflate a fresh flipper,
 * which restarts the loop from the start.
 */
internal object WidgetMarquee {
    /** Gap between the end of one title and the start of the next, in dp. */
    private const val GAP_DP = 16f

    /** Constant scroll speed, matching `MarqueeText._scrollSpeed`. */
    private const val SPEED_DP_PER_SECOND = 30f

    /** Static hold between slides, matching `AppDurations.marqueeHold`. */
    private const val HOLD_MS = 2000

    /** Title size, matching `TrackText`'s 15 sp title. */
    private const val TITLE_SIZE_SP = 15f

    /**
     * Slide durations. Each has a pair of mirrored layouts whose in/out
     * animations and flip interval are baked into XML, because a flipper
     * animation cannot be set from a RemoteViews action.
     */
    private val DURATIONS_MS = intArrayOf(
        3000,
        3800,
        4800,
        6000,
        7500,
        9500,
        12000,
        15000,
        19000,
        24000,
        30000,
        38000,
    )

    private val LAYOUTS_A = intArrayOf(
        R.layout.widget_marquee_3000_a,
        R.layout.widget_marquee_3800_a,
        R.layout.widget_marquee_4800_a,
        R.layout.widget_marquee_6000_a,
        R.layout.widget_marquee_7500_a,
        R.layout.widget_marquee_9500_a,
        R.layout.widget_marquee_12000_a,
        R.layout.widget_marquee_15000_a,
        R.layout.widget_marquee_19000_a,
        R.layout.widget_marquee_24000_a,
        R.layout.widget_marquee_30000_a,
        R.layout.widget_marquee_38000_a,
    )

    private val LAYOUTS_B = intArrayOf(
        R.layout.widget_marquee_3000_b,
        R.layout.widget_marquee_3800_b,
        R.layout.widget_marquee_4800_b,
        R.layout.widget_marquee_6000_b,
        R.layout.widget_marquee_7500_b,
        R.layout.widget_marquee_9500_b,
        R.layout.widget_marquee_12000_b,
        R.layout.widget_marquee_15000_b,
        R.layout.widget_marquee_19000_b,
        R.layout.widget_marquee_24000_b,
        R.layout.widget_marquee_30000_b,
        R.layout.widget_marquee_38000_b,
    )

    /**
     * Renders the scrolling title when the title overflows while playing;
     * otherwise renders the static Glance text (also the pre-Android 12
     * fallback, where nested RemoteViews cannot be recycled).
     */
    @Composable
    internal fun MarqueeTitle(
        title: String,
        snapshot: WidgetSnapshot,
        colors: WidgetColors,
        titleWidth: Dp,
    ) {
        val context = LocalContext.current
        val remoteViews =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                build(context, title, snapshot, colors, titleWidth)
            } else {
                null
            }
        if (remoteViews != null) {
            AndroidRemoteViews(
                remoteViews = remoteViews,
                modifier = GlanceModifier.fillMaxWidth(),
            )
        } else {
            Text(
                text = title,
                modifier = GlanceModifier.fillMaxWidth(),
                style = TextStyle(
                    color = ColorProvider(Color(colors.title)),
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Bold,
                ),
                maxLines = 1,
            )
        }
    }

    /**
     * Builds the flipper title, or null when the title fits, the box has no
     * width, or playback is paused.
     */
    @RequiresApi(Build.VERSION_CODES.S)
    private fun build(
        context: Context,
        title: String,
        snapshot: WidgetSnapshot,
        colors: WidgetColors,
        titleWidth: Dp,
    ): RemoteViews? {
        if (!snapshot.playing || title.isEmpty() || titleWidth.value <= 0f) {
            return null
        }
        val metrics = context.resources.displayMetrics
        val boxPx = titleWidth.value * metrics.density
        val titlePx = measureTitlePx(title, metrics)
        if (titlePx <= boxPx) return null

        val pageDp = titlePx / metrics.density + GAP_DP
        val bucket = bucketFor(pageDp)
        // Alternating between two identical layouts on title changes makes the
        // host inflate a fresh flipper, restarting the scroll at the start.
        val variant = (snapshot.trackRevision and 1L).toInt()
        val layoutId = if (variant == 0) LAYOUTS_A[bucket] else LAYOUTS_B[bucket]
        val rv = RemoteViews(context.packageName, layoutId)
        rv.setTextViewText(R.id.widget_marquee_page_a, title)
        rv.setTextViewText(R.id.widget_marquee_page_b, title)
        rv.setTextColor(R.id.widget_marquee_page_a, colors.title)
        rv.setTextColor(R.id.widget_marquee_page_b, colors.title)
        rv.setViewLayoutWidth(
            R.id.widget_marquee_page_a,
            pageDp,
            TypedValue.COMPLEX_UNIT_DIP,
        )
        rv.setViewLayoutWidth(
            R.id.widget_marquee_page_b,
            pageDp,
            TypedValue.COMPLEX_UNIT_DIP,
        )
        rv.setInt(
            R.id.widget_marquee_flipper,
            "setFlipInterval",
            DURATIONS_MS[bucket] + HOLD_MS,
        )
        return rv
    }

    private fun measureTitlePx(
        title: String,
        metrics: android.util.DisplayMetrics,
    ): Float {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = Typeface.DEFAULT_BOLD
            textSize = TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_SP,
                TITLE_SIZE_SP,
                metrics,
            )
        }
        return paint.measureText(title)
    }

    /** First duration long enough to keep the scroll near the target speed. */
    private fun bucketFor(pageDp: Float): Int {
        val idealMs = pageDp / SPEED_DP_PER_SECOND * 1000f
        val index = DURATIONS_MS.indexOfFirst { it >= idealMs }
        return if (index >= 0) index else DURATIONS_MS.lastIndex
    }
}
