package com.dynamjobs.alloy.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.util.Log
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/** Corner radius of the square shape's cover thumbnail, in dp. */
private const val SQUARE_COVER_CORNER_DP = 12f

/** Snapshot plus the bitmaps decoded for it. */
internal data class WidgetRenderState(
    val snapshot: WidgetSnapshot,
    val cover: Bitmap?,
    val backdrop: Bitmap?,
)

/**
 * Live state the Glance composition collects.
 *
 * Glance keeps a widget session's composition alive for a while after an
 * update, and updates sent meanwhile reuse that composition instead of calling
 * [AlloyWidget.provideGlance] again. Publishing the snapshot as a [StateFlow]
 * makes the composition recompose from fresh data even within a session.
 */
internal object AlloyWidgetState {
    private val mutex = Mutex()
    private val _renderState = MutableStateFlow<WidgetRenderState?>(null)

    /** Current snapshot and bitmaps, or null before the first load. */
    val renderState: StateFlow<WidgetRenderState?> = _renderState.asStateFlow()

    /**
     * Loads the persisted snapshot for a newly started widget session.
     *
     * A fresh process starts empty; a session started while the app is alive
     * already has the latest state published by [reload].
     */
    suspend fun seed(context: Context) {
        mutex.withLock {
            if (_renderState.value == null) {
                _renderState.value = load(context.applicationContext, null)
            }
        }
    }

    /** Reloads the persisted snapshot after a Dart update. */
    suspend fun reload(context: Context) {
        mutex.withLock {
            val previous = _renderState.value
            _renderState.value = load(context.applicationContext, previous)
        }
    }

    private suspend fun load(
        context: Context,
        previous: WidgetRenderState?,
    ): WidgetRenderState {
        val snapshot = AlloyWidgetPreferences.read(context)
        val previousSnapshot = previous?.snapshot
        // The cover file keeps its name from track to track, so the revision
        // written with it is what tells a new image apart from the old one.
        val sameFiles =
            previousSnapshot != null &&
                snapshot.coverRevision == previousSnapshot.coverRevision &&
                snapshot.coverPath == previousSnapshot.coverPath &&
                snapshot.backdropPath == previousSnapshot.backdropPath &&
                snapshot.shape == previousSnapshot.shape
        val decodedCover = when {
            !snapshot.coverEnabled -> null
            sameFiles && previousSnapshot.coverEnabled -> previous.cover
            else -> decodeImage(snapshot.coverPath)
        }
        // The square shape draws the cover as a rounded thumbnail, so its
        // corners are cut in the bitmap itself; Glance's Image cannot clip.
        val cover = if (
            decodedCover != null &&
            snapshot.shape == WidgetShape.SQUARE &&
            !(sameFiles && previousSnapshot.coverEnabled)
        ) {
            roundCorners(decodedCover, context)
        } else {
            decodedCover
        }
        val backdrop = when {
            snapshot.background != WidgetBackground.BLURRED_COVER -> null
            sameFiles && previousSnapshot.background == WidgetBackground.BLURRED_COVER ->
                previous.backdrop
            else -> decodeImage(snapshot.backdropPath)
        }
        return WidgetRenderState(snapshot, cover, backdrop)
    }

    /** Cuts the cover's corners to the thumbnail radius of the square shape. */
    private fun roundCorners(bitmap: Bitmap, context: Context): Bitmap {
        val radius = SQUARE_COVER_CORNER_DP * context.resources.displayMetrics.density
        val output = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = BitmapShader(bitmap, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP)
        }
        Canvas(output).drawRoundRect(
            RectF(0f, 0f, bitmap.width.toFloat(), bitmap.height.toFloat()),
            radius,
            radius,
            paint,
        )
        return output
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
}
