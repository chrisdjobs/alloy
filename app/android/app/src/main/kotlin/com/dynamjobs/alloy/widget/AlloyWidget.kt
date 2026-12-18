package com.dynamjobs.alloy.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.util.Log
import androidx.glance.GlanceId
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.provideContent
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Android home-screen widget with playback controls and the current track. */
class AlloyWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val snapshot = AlloyWidgetPreferences.read(context)
        // Decode once here, off the main thread, so every draw reuses the
        // same bitmaps and RemoteViews never carries fresh allocations.
        val backdrop = if (snapshot.background == WidgetBackground.BLURRED_COVER) {
            decodeImage(snapshot.backdropPath)
        } else {
            null
        }
        val cover = if (snapshot.coverEnabled) {
            decodeImage(snapshot.coverPath)
        } else {
            null
        }
        provideContent { WidgetContent(snapshot, cover, backdrop) }
    }
}

/** Receiver Glance uses to discover and update the widget. */
class AlloyWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = AlloyWidget()
}

/** Decodes an opaque JPEG mirror; null keeps the drawn fallback. */
private suspend fun decodeImage(path: String?): Bitmap? {
    if (path == null) return null
    return withContext(Dispatchers.IO) {
        if (!File(path).exists()) return@withContext null
        try {
            val options = BitmapFactory.Options().apply {
                // Covers are opaque and only shown small; half the memory.
                inPreferredConfig = Bitmap.Config.RGB_565
            }
            BitmapFactory.decodeFile(path, options)
        } catch (error: Exception) {
            Log.w("AlloyWidget", "Could not decode widget image", error)
            null
        }
    }
}
