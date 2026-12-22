package com.dynamjobs.alloy

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.util.Log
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
 * of short windows as the buffers arrive, so nothing but the peaks survives a
 * decode.
 */
internal object WaveformDecoder {
    /** Audio the analysis consumes before it emits one energy window. */
    private const val WINDOW_MS = 250.0

    /** Samples per second the envelope really needs; the rest is skipped. */
    private const val ENVELOPE_RATE = 8000.0

    private const val TIMEOUT_US = 10_000L

    /** Decoders one request may run at the same time. */
    private const val MAX_WORKERS = 16

    /** Shortest stretch of audio worth its own decoder. */
    private const val MIN_CHUNK_US = 5_000_000L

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
     *
     * The synchronous codec charges one round trip to the codec process per
     * compressed frame: measured on a mid-range phone that is ~2.5 ms per
     * frame, ~24 s for a four minute MP3, while the codec process sits at 10 %
     * CPU. No loop change removes the round trip, so the track is cut into
     * ranges that decode at the same time and the wall clock divides by the
     * worker count.
     */
    fun peaks(path: String, sampleCount: Int, isCancelled: () -> Boolean): List<Double>? {
        require(sampleCount > 0) { "sampleCount must be positive" }
        val startedAt = System.nanoTime()
        val durationUs = trackDurationUs(path) ?: return null
        val workers = workerCount(durationUs)
        var windows = analyze(path, durationUs, workers, isCancelled)
        if (windows == null && workers > 1 && !isCancelled()) {
            // A device that refuses the extra codec instances still gets a
            // waveform, one range at a time, instead of none.
            windows = analyze(path, durationUs, 1, isCancelled)
        }
        val lastWindow = windows?.keys?.maxOrNull() ?: return null

        val envelope = DoubleArray(lastWindow.toInt() + 1)
        for ((index, accumulator) in windows) {
            envelope[index.toInt()] =
                if (accumulator[1] <= 0.0) 0.0 else sqrt(accumulator[0] / accumulator[1])
        }
        Log.i(
            "AlloyWaveform",
            "peaks in ${(System.nanoTime() - startedAt) / 1_000_000} ms, " +
                "workers=$workers windows=${envelope.size}",
        )
        return resample(normalize(envelope.toList()), sampleCount)
    }

    /**
     * Energy of the whole track as `window index -> [sum of squares, sample
     * count]`, decoded by [workers] ranges at the same time, or null when the
     * listener skipped the track or a decoder failed.
     */
    private fun analyze(
        path: String,
        durationUs: Long,
        workers: Int,
        isCancelled: () -> Boolean,
    ): Map<Long, DoubleArray>? {
        val chunkUs = durationUs / workers
        val results = arrayOfNulls<Map<Long, DoubleArray>>(workers)
        val threads = List(workers) { index ->
            val chunk = Chunk(
                startUs = index * chunkUs,
                endUs = if (index == workers - 1) Long.MAX_VALUE else (index + 1) * chunkUs,
            )
            Thread({
                results[index] = try {
                    decodeChunk(path, chunk, isCancelled)
                } catch (_: Exception) {
                    null
                }
            }, "AlloyWaveform-$index")
        }
        threads.forEach(Thread::start)
        threads.forEach(Thread::join)

        val windows = HashMap<Long, DoubleArray>()
        for (result in results) {
            if (result == null) return null
            for ((index, accumulator) in result) {
                val merged = windows.getOrPut(index) { DoubleArray(2) }
                merged[0] += accumulator[0]
                merged[1] += accumulator[1]
            }
        }
        return windows
    }

    /** Stretch of the track one decoder is responsible for. */
    private class Chunk(val startUs: Long, val endUs: Long)

    /** Duration of the audio track of [path], or null when it has none. */
    private fun trackDurationUs(path: String): Long? {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(path)
            val track = findAudioTrack(extractor) ?: return null
            val format = track.format
            return if (format.containsKey(MediaFormat.KEY_DURATION)) {
                format.getLong(MediaFormat.KEY_DURATION)
            } else {
                0L
            }
        } finally {
            extractor.release()
        }
    }

    /**
     * Decoders worth starting for a track of [durationUs].
     *
     * The codec process is latency bound, not CPU bound: each decoder blocks on
     * the codec most of the time, so the count is not capped by the core count.
     * Measured on a mid-range phone, throughput stops improving past
     * [MAX_WORKERS] decoders and drops with twice as many. The track length
     * keeps short tracks and streams without a known duration on one decoder.
     */
    private fun workerCount(durationUs: Long): Int {
        if (durationUs <= 0L) return 1
        val byLength = (durationUs / MIN_CHUNK_US).toInt().coerceAtLeast(1)
        return minOf(MAX_WORKERS, byLength)
    }

    /**
     * Energy of [chunk] as `window index -> [sum of squares, sample count]`,
     * or null when the listener skipped the track or the codec failed.
     *
     * The window index comes from the sample's own presentation time, so the
     * decoded ranges merge without either decoder knowing where the other cut.
     */
    private fun decodeChunk(
        path: String,
        chunk: Chunk,
        isCancelled: () -> Boolean,
    ): Map<Long, DoubleArray>? {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            extractor.setDataSource(path)
            val track = findAudioTrack(extractor) ?: return null
            val format = track.format
            extractor.selectTrack(track.index)
            if (chunk.startUs > 0L) {
                extractor.seekTo(chunk.startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            }
            val sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            val channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            // Skipping samples barely changes a 1.25 s bar of the seek bar and
            // keeps the analysis loop at a fraction of the decode cost.
            val stride = max(1, (sampleRate * channels / ENVELOPE_RATE).toInt())
            val microsPerSample = 1_000_000.0 / (sampleRate.toDouble() * channels)
            val windowUs = WINDOW_MS * 1000.0

            codec = MediaCodec.createDecoderByType(track.mime)
            codec.configure(format, null, null, 0)
            codec.start()

            val windows = HashMap<Long, DoubleArray>()
            val bufferInfo = MediaCodec.BufferInfo()
            var inputDone = false
            var pcmFloat = false

            while (true) {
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
                val outIndex = codec.dequeueOutputBuffer(bufferInfo, TIMEOUT_US)
                if (outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val outputFormat = codec.outputFormat
                    pcmFloat = outputFormat.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                        outputFormat.getInteger(MediaFormat.KEY_PCM_ENCODING) ==
                        AudioFormat.ENCODING_PCM_FLOAT
                    continue
                }
                if (outIndex < 0) continue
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
                        val positionUs =
                            bufferInfo.presentationTimeUs + index * microsPerSample
                        if (positionUs >= chunk.endUs) break
                        if (positionUs >= chunk.startUs) {
                            val value = if (pcmFloat) {
                                output.getFloat(bufferInfo.offset + index * 4).toDouble()
                            } else {
                                output.getShort(bufferInfo.offset + index * 2) / 32768.0
                            }
                            val accumulator = windows.getOrPut(
                                (positionUs / windowUs).toLong(),
                            ) { DoubleArray(2) }
                            accumulator[0] += value * value
                            accumulator[1] += 1.0
                        }
                        index += stride
                    }
                }
                val endOfStream = bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                val chunkDone = bufferInfo.presentationTimeUs >= chunk.endUs
                codec.releaseOutputBuffer(outIndex, false)
                if (endOfStream || chunkDone) return windows
            }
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
                    val from = sampleAt(source, srcBytesPerFrame, index, srcChannel)
                    val to = sampleAt(source, srcBytesPerFrame, index + 1, srcChannel)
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

        /**
         * Sample of [channel] at [index], where -1 is the last frame of the
         * previous chunk: a pending position just below zero spans the chunk
         * boundary and interpolates between both frames.
         */
        private fun sampleAt(
            source: ByteBuffer,
            srcBytesPerFrame: Int,
            index: Int,
            channel: Int,
        ): Short {
            if (index < 0) return lastFrame?.get(channel) ?: 0
            return source.getShort(index * srcBytesPerFrame + channel * 2)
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
