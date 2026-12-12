package com.dynamjobs.alloy

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.sqrt

/**
 * Streaming audio analysis on top of the platform decoder.
 *
 * The previous path decoded the whole track into a temporary WAV at 8 kHz and
 * reduced that file to peaks in Dart: the per-sample resample loop and the file
 * round trip made a five minute track take several seconds. This keeps the PCM
 * in memory only for the current codec buffer and accumulates the RMS energy
 * of short windows as the buffers arrive, so a track costs one streaming
 * decode and nothing else.
 */
internal object WaveformDecoder {
    /** Audio the analysis consumes before it emits one energy window. */
    private const val WINDOW_MS = 250.0

    /** Samples per second the envelope really needs; the rest is skipped. */
    private const val ENVELOPE_RATE = 8000.0

    private const val TIMEOUT_US = 10_000L

    /** Audio track of [extractor], or null when the file has none. */
    private class AudioTrack(
        val index: Int,
        val format: MediaFormat,
        val mime: String,
    )

    private fun findAudioTrack(extractor: MediaExtractor): AudioTrack? {
        for (index in 0 until extractor.trackCount) {
            val format = extractor.getTrackFormat(index)
            val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
            if (mime.startsWith("audio/")) {
                return AudioTrack(index, format, mime)
            }
        }
        return null
    }

    /**
     * Normalized peaks (0.0–1.0) of [sampleCount] points for the audio at
     * [path], or null when the file has no decodable audio track.
     *
     * [isCancelled] is polled between codec buffers so a track the listener
     * skipped stops the decode within a few milliseconds.
     */
    fun peaks(path: String, sampleCount: Int, isCancelled: () -> Boolean): List<Double>? {
        require(sampleCount > 0) { "sampleCount must be positive" }
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            extractor.setDataSource(path)
            val track = findAudioTrack(extractor) ?: return null
            extractor.selectTrack(track.index)
            val sampleRate = track.format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            val channels = track.format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            codec = MediaCodec.createDecoderByType(track.mime)
            codec.configure(track.format, null, null, 0)
            codec.start()

            val samplesPerWindow = max(
                1,
                (sampleRate * channels * WINDOW_MS / 1000.0).toInt(),
            )
            // Skipping samples barely changes a 1.25 s bar of the seek bar and
            // keeps the analysis loop at a fraction of the decode cost.
            val stride = max(1, (sampleRate * channels / ENVELOPE_RATE).toInt())

            val windows = ArrayList<Double>()
            var windowSquares = 0.0
            var windowSamples = 0

            fun flushWindow() {
                if (windowSamples == 0) return
                windows.add(sqrt(windowSquares / windowSamples))
                windowSquares = 0.0
                windowSamples = 0
            }

            val bufferInfo = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            var pcmFloat = false

            while (!outputDone) {
                if (isCancelled()) return null
                if (!inputDone) {
                    val inIndex = codec.dequeueInputBuffer(TIMEOUT_US)
                    if (inIndex >= 0) {
                        val input = codec.getInputBuffer(inIndex)!!
                        val size = extractor.readSampleData(input, 0)
                        if (size < 0) {
                            codec.queueInputBuffer(
                                inIndex,
                                0,
                                0,
                                0,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                            )
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(
                                inIndex,
                                0,
                                size,
                                extractor.sampleTime,
                                0,
                            )
                            extractor.advance()
                        }
                    }
                }
                when (val outIndex = codec.dequeueOutputBuffer(bufferInfo, TIMEOUT_US)) {
                    MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val out = codec.outputFormat
                        pcmFloat = out.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                            out.getInteger(MediaFormat.KEY_PCM_ENCODING) ==
                            AudioFormat.ENCODING_PCM_FLOAT
                    }
                    else -> if (outIndex >= 0) {
                        if (bufferInfo.size > 0) {
                            val output = codec.getOutputBuffer(outIndex)!!
                            output.position(bufferInfo.offset)
                            output.limit(bufferInfo.offset + bufferInfo.size)
                            output.order(ByteOrder.LITTLE_ENDIAN)
                            val count = if (pcmFloat) {
                                output.asFloatBuffer().remaining()
                            } else {
                                output.asShortBuffer().remaining()
                            }
                            var index = 0
                            while (index < count) {
                                val value = if (pcmFloat) {
                                    output.getFloat(bufferInfo.offset + index * 4).toDouble()
                                } else {
                                    output.getShort(bufferInfo.offset + index * 2) / 32768.0
                                }
                                windowSquares += value * value
                                windowSamples++
                                if (windowSamples >= samplesPerWindow) flushWindow()
                                index += stride
                            }
                        }
                        if (bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) {
                            outputDone = true
                        }
                        codec.releaseOutputBuffer(outIndex, false)
                    }
                }
            }
            flushWindow()
            if (windows.isEmpty()) return null
            return resample(normalize(windows), sampleCount)
        } finally {
            try {
                codec?.stop()
            } catch (_: IllegalStateException) {
                // The codec never started; nothing to stop.
            }
            codec?.release()
            extractor.release()
        }
    }

    /** Scales [windows] so the loudest one is 1.0. */
    private fun normalize(windows: List<Double>): List<Double> {
        var peak = 0.0
        for (value in windows) {
            if (value > peak) peak = value
        }
        if (peak <= 0) return windows
        return windows.map { it / peak }
    }

    /**
     * Reshapes [windows] to exactly [sampleCount] values: neighbours are
     * averaged when there are too many, interpolated when there are too few.
     */
    private fun resample(windows: List<Double>, sampleCount: Int): List<Double> {
        if (windows.size == sampleCount) return windows
        if (windows.size == 1) return List(sampleCount) { windows.first() }
        val output = ArrayList<Double>(sampleCount)
        if (windows.size > sampleCount) {
            for (i in 0 until sampleCount) {
                val start = (i.toLong() * windows.size / sampleCount).toInt()
                val end = ((i + 1).toLong() * windows.size / sampleCount).toInt()
                var sum = 0.0
                var count = 0
                for (j in start until max(end, start + 1)) {
                    sum += windows[j]
                    count++
                }
                output.add(if (count == 0) 0.0 else sum / count)
            }
            return output
        }
        val ratio = (windows.size - 1).toDouble() / (sampleCount - 1).toDouble()
        for (i in 0 until sampleCount) {
            val position = i * ratio
            val index = floor(position).toInt().coerceAtMost(windows.size - 2)
            val fraction = position - index
            output.add(windows[index] + fraction * (windows[index + 1] - windows[index]))
        }
        return output
    }

    /**
     * Raw little-endian PCM of [data] (an encoded segment in [formatHint]
     * form) resampled to [sampleRate] and [channels], without header.
     *
     * Used by the share video, whose encoder only takes 44.1 kHz stereo. A
     * damaged segment returns null and the card is shared as an image.
     */
    fun decodePcm(
        data: ByteArray,
        formatHint: String,
        sampleRate: Int,
        channels: Int,
        cacheDir: File,
    ): ByteArray? {
        val input = File(cacheDir, "alloy_pcm_${System.nanoTime()}.$formatHint")
        input.writeBytes(data)
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            extractor.setDataSource(input.absolutePath)
            val track = findAudioTrack(extractor) ?: return null
            extractor.selectTrack(track.index)
            val srcRate = track.format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            val srcChannels = track.format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            val passthrough = srcRate == sampleRate && srcChannels == channels
            codec = MediaCodec.createDecoderByType(track.mime)
            codec.configure(track.format, null, null, 0)
            codec.start()

            val output = ByteArrayOutputStream()
            val converter = if (passthrough) null else PcmConverter(
                srcRate = srcRate,
                srcChannels = srcChannels,
                dstRate = sampleRate,
                dstChannels = channels,
            )
            val bufferInfo = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false
            while (!outputDone) {
                if (!inputDone) {
                    val inIndex = codec.dequeueInputBuffer(TIMEOUT_US)
                    if (inIndex >= 0) {
                        val buffer = codec.getInputBuffer(inIndex)!!
                        val size = extractor.readSampleData(buffer, 0)
                        if (size < 0) {
                            codec.queueInputBuffer(
                                inIndex,
                                0,
                                0,
                                0,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                            )
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(
                                inIndex,
                                0,
                                size,
                                extractor.sampleTime,
                                0,
                            )
                            extractor.advance()
                        }
                    }
                }
                val outIndex = codec.dequeueOutputBuffer(bufferInfo, TIMEOUT_US)
                if (outIndex >= 0) {
                    if (bufferInfo.size > 0) {
                        val buffer = codec.getOutputBuffer(outIndex)!!
                        buffer.position(bufferInfo.offset)
                        buffer.limit(bufferInfo.offset + bufferInfo.size)
                        val chunk = ByteArray(bufferInfo.size)
                        buffer.get(chunk)
                        output.write(converter?.convert(chunk) ?: chunk)
                    }
                    if (bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) {
                        outputDone = true
                    }
                    codec.releaseOutputBuffer(outIndex, false)
                }
            }
            converter?.flush()?.let(output::write)
            return output.toByteArray()
        } finally {
            try {
                codec?.stop()
            } catch (_: IllegalStateException) {
                // The codec never started; nothing to stop.
            }
            codec?.release()
            extractor.release()
            input.delete()
        }
    }

    /**
     * Linear-interpolation PCM conversion between sample rates and channel
     * counts. Keeps the fractional position and last frame between chunks, so
     * a long segment converts without buffering all of it.
     */
    private class PcmConverter(
        private val srcRate: Int,
        private val srcChannels: Int,
        private val dstRate: Int,
        private val dstChannels: Int,
    ) {
        private val step = srcRate.toDouble() / dstRate.toDouble()
        private var position = 0.0
        private var lastFrame: ShortArray? = null

        /** Converts [chunk] (16-bit little-endian PCM) and returns the result. */
        fun convert(chunk: ByteArray): ByteArray {
            val srcBytesPerFrame = srcChannels * 2
            val dstBytesPerFrame = dstChannels * 2
            val frames = chunk.size / srcBytesPerFrame
            if (frames == 0) return ByteArray(0)
            val source = ByteBuffer.wrap(chunk).order(ByteOrder.LITTLE_ENDIAN)
            val maxFrames = (frames / step).toInt() + 2
            val result = ByteBuffer.allocate(maxFrames * dstBytesPerFrame).order(ByteOrder.LITTLE_ENDIAN)
            while (true) {
                val index = floor(position).toInt()
                if (index + 1 >= frames) break
                val fraction = position - index
                for (channel in 0 until dstChannels) {
                    val srcChannel = if (channel < srcChannels) channel else 0
                    val from = source.getShort(index * srcBytesPerFrame + srcChannel * 2)
                    val to = source.getShort((index + 1) * srcBytesPerFrame + srcChannel * 2)
                    result.putShort((from + (to - from) * fraction).toInt().toShort())
                }
                position += step
            }
            lastFrame = ShortArray(srcChannels) { channel ->
                source.getShort((frames - 1) * srcBytesPerFrame + channel * 2)
            }
            position -= frames
            val bytes = result.array()
            val size = result.position()
            return if (size == bytes.size) bytes else bytes.copyOf(size)
        }

        /** Emits the frame still held by the filter, once the input ended. */
        fun flush(): ByteArray {
            val frame = lastFrame ?: return ByteArray(0)
            val result = ByteBuffer.allocate(dstChannels * 2).order(ByteOrder.LITTLE_ENDIAN)
            for (channel in 0 until dstChannels) {
                result.putShort(frame[if (channel < srcChannels) channel else 0])
            }
            return result.array()
        }
    }
}
