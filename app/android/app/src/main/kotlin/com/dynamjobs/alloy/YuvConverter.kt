package com.dynamjobs.alloy

import android.media.Image

/**
 * Converts the RGBA frames produced by `dart:ui` into the YUV input of the
 * H.264 encoder.
 */
internal object YuvConverter {
    /**
     * I420 bytes of [rgba] (4 bytes per pixel, alpha ignored).
     *
     * Chroma takes the value of the top-left pixel of each 2x2 block, the same
     * conversion the previous plugin shipped, so exported colours stay as they
     * were.
     */
    fun rgbaToYuv420(rgba: ByteArray, width: Int, height: Int): ByteArray {
        val frameSize = width * height
        val yuv = ByteArray(frameSize + frameSize / 2)
        var yIndex = 0
        var uIndex = frameSize
        var vIndex = frameSize + frameSize / 4
        for (row in 0 until height) {
            val rowStart = row * width * 4
            for (column in 0 until width) {
                val pixel = rowStart + column * 4
                val r = rgba[pixel].toInt() and 0xFF
                val g = rgba[pixel + 1].toInt() and 0xFF
                val b = rgba[pixel + 2].toInt() and 0xFF
                val y = ((66 * r + 129 * g + 25 * b + 128) shr 8) + 16
                yuv[yIndex++] = y.coerceIn(0, 255).toByte()
                if (row % 2 == 0 && column % 2 == 0) {
                    val u = ((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128
                    val v = ((112 * r - 94 * g - 18 * b + 128) shr 8) + 128
                    yuv[uIndex++] = u.coerceIn(0, 255).toByte()
                    yuv[vIndex++] = v.coerceIn(0, 255).toByte()
                }
            }
        }
        return yuv
    }

    /** Copies the planar [yuv] frame into the encoder input [image]. */
    fun fillImage(image: Image, yuv: ByteArray, width: Int, height: Int) {
        val planes = image.planes
        val halfWidth = width / 2
        val halfHeight = height / 2
        val chromaSize = halfWidth * halfHeight
        copyPlane(planes[0], yuv, offset = 0, width = width, height = height)
        copyPlane(
            planes[1],
            yuv,
            offset = width * height,
            width = halfWidth,
            height = halfHeight,
        )
        copyPlane(
            planes[2],
            yuv,
            offset = width * height + chromaSize,
            width = halfWidth,
            height = halfHeight,
        )
    }

    private fun copyPlane(
        plane: Image.Plane,
        source: ByteArray,
        offset: Int,
        width: Int,
        height: Int,
    ) {
        val buffer = plane.buffer
        val base = buffer.position()
        val rowStride = plane.rowStride
        val pixelStride = plane.pixelStride
        var sourceIndex = offset
        for (row in 0 until height) {
            val rowStart = base + row * rowStride
            for (column in 0 until width) {
                buffer.put(rowStart + column * pixelStride, source[sourceIndex++])
            }
        }
    }
}
