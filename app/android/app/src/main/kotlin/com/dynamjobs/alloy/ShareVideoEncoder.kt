package com.dynamjobs.alloy

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Handler
import android.os.Looper
import java.nio.ByteBuffer
import java.util.ArrayDeque
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

/**
 * Encodes the share card into an MP4: RGBA frames become H.264 and raw PCM
 * becomes AAC.
 *
 * All codec work runs on one worker thread, never on the platform thread. The
 * plugin this replaces converted every frame on the platform thread and
 * blocked when the codec queue filled, which froze the app until Android
 * showed its ANR dialog. Calls are sequential: the caller waits for one frame
 * to be accepted before sending the next, so only one uncompressed frame sits
 * in memory.
 */
internal class ShareVideoEncoder(
    private val width: Int,
    private val height: Int,
    private val fps: Int,
    private val videoBitrate: Int,
    private val audioBitrate: Int,
    private val sampleRate: Int,
    private val audioChannels: Int,
    private val pcm: ByteArray,
    private val outputPath: String,
) {
    private class EncodedSample(
        val isVideo: Boolean,
        val data: ByteArray,
        val presentationTimeUs: Long,
        val flags: Int,
    )

    private val worker = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "AlloyShareVideo")
    }
    private val mainHandler = Handler(Looper.getMainLooper())
    private val pendingSamples = ArrayDeque<EncodedSample>()
    private val bytesPerFrame = audioChannels * BYTES_PER_SAMPLE

    private var videoEncoder: MediaCodec? = null
    private var audioEncoder: MediaCodec? = null
    private var muxer: MediaMuxer? = null
    private var videoTrack = -1
    private var audioTrack = -1
    private var muxerStarted = false
    private var released = false
    private var videoFrameIndex = 0L
    private var audioOffset = 0
    private var audioFramesQueued = 0L
    private var failure: Throwable? = null

    @Volatile
    private var closed = false

    /** Creates the codecs and the muxer; [onDone] runs on the main thread. */
    fun start(onDone: (Throwable?) -> Unit) {
        submit(onDone) { startInternal() }
    }

    /** Encodes [rgba] as [repeatCount] consecutive frames of this video. */
    fun appendFrame(rgba: ByteArray, repeatCount: Int, onDone: (Throwable?) -> Unit) {
        submit(onDone) { appendInternal(rgba, repeatCount) }
    }

    /** Flushes both encoders and closes the MP4; [onDone] on the main thread. */
    fun finish(onDone: (Throwable?) -> Unit) {
        submit(onDone, closeAfter = true) { finishInternal() }
    }

    /** Stops the session and frees its codecs, even after a failure. */
    fun cancel() {
        submit(null) {
            release()
            shutdown()
        }
    }

    private fun submit(
        onDone: ((Throwable?) -> Unit)?,
        closeAfter: Boolean = false,
        block: () -> Unit,
    ) {
        val failed = failure
        if (failed != null || closed) {
            val error = failed ?: IllegalStateException("The video encoder is closed")
            if (onDone != null) mainHandler.post { onDone(error) }
            return
        }
        try {
            worker.execute {
                val error = try {
                    block()
                    if (closeAfter) shutdown()
                    null
                } catch (error: Throwable) {
                    failure = error
                    release()
                    shutdown()
                    error
                }
                if (onDone != null) mainHandler.post { onDone(error) }
            }
        } catch (error: RejectedExecutionException) {
            if (onDone != null) mainHandler.post { onDone(error) }
        }
    }

    private fun shutdown() {
        closed = true
        worker.shutdown()
    }

    private fun startInternal() {
        require(width > 0 && height > 0 && width % 2 == 0 && height % 2 == 0) {
            "The video size must be positive and even"
        }
        require(fps > 0) { "The frame rate must be positive" }
        require(pcm.isNotEmpty()) { "The PCM track is empty" }
        require(sampleRate > 0 && (audioChannels == 1 || audioChannels == 2)) {
            "Unsupported audio format"
        }
        require(audioBitrate > 0 && videoBitrate > 0) { "Invalid bitrate" }

        val video = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        videoEncoder = video
        val colorFormat = MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible
        val colorFormats = video.codecInfo
            .getCapabilitiesForType(MediaFormat.MIMETYPE_VIDEO_AVC)
            .colorFormats
        check(colorFormats.contains(colorFormat)) {
            "The video encoder does not accept flexible YUV input"
        }
        val videoFormat = MediaFormat.createVideoFormat(
            MediaFormat.MIMETYPE_VIDEO_AVC,
            width,
            height,
        ).apply {
            setInteger(MediaFormat.KEY_BIT_RATE, videoBitrate)
            setInteger(MediaFormat.KEY_FRAME_RATE, fps)
            setInteger(MediaFormat.KEY_COLOR_FORMAT, colorFormat)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        }
        video.configure(videoFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        video.start()

        val audioFormat = MediaFormat.createAudioFormat(
            MediaFormat.MIMETYPE_AUDIO_AAC,
            sampleRate,
            audioChannels,
        ).apply {
            setInteger(MediaFormat.KEY_BIT_RATE, audioBitrate)
            setInteger(
                MediaFormat.KEY_AAC_PROFILE,
                MediaCodecInfo.CodecProfileLevel.AACObjectLC,
            )
        }
        val audio = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        audioEncoder = audio
        audio.configure(audioFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        audio.start()

        muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
    }

    private fun appendInternal(rgba: ByteArray, repeatCount: Int) {
        check(repeatCount > 0) { "The frame repeat must be positive" }
        check(rgba.size == width * height * 4) {
            "Unexpected frame size: ${rgba.size}"
        }
        val video = checkNotNull(videoEncoder) { "The video encoder is not ready" }
        val audio = checkNotNull(audioEncoder) { "The audio encoder is not ready" }
        // Converting once covers every repeated frame of a still card.
        val yuv = YuvConverter.rgbaToYuv420(rgba, width, height)
        val audioChunk = bytesPerVideoFrame()
        for (index in 0 until repeatCount) {
            val ptsUs = videoFrameIndex * 1_000_000L / fps
            feedVideo(video, yuv, ptsUs)
            drain(video, isVideo = true, endOfStream = false)
            feedAudio(audio, audioChunk)
            drain(audio, isVideo = false, endOfStream = false)
            videoFrameIndex++
        }
    }

    private fun feedVideo(encoder: MediaCodec, yuv: ByteArray, ptsUs: Long) {
        val index = dequeueInput(encoder, isVideo = true)
        val image = checkNotNull(encoder.getInputImage(index)) {
            "The video encoder exposes no input image"
        }
        YuvConverter.fillImage(image, yuv, width, height)
        encoder.queueInputBuffer(index, 0, yuv.size, ptsUs, 0)
    }

    private fun feedAudio(encoder: MediaCodec, maxBytes: Int) {
        val remaining = pcm.size - audioOffset
        if (remaining <= 0) return
        var end = audioOffset + minOf(maxBytes, remaining)
        end -= (end - audioOffset) % bytesPerFrame
        while (audioOffset < end) {
            val index = dequeueInput(encoder, isVideo = false)
            val buffer = checkNotNull(encoder.getInputBuffer(index)) {
                "The audio encoder exposes no input buffer"
            }
            buffer.clear()
            val capacity = buffer.capacity() / bytesPerFrame * bytesPerFrame
            check(capacity > 0) { "The AAC input buffer is too small" }
            val size = minOf(end - audioOffset, capacity)
            buffer.put(pcm, audioOffset, size)
            val ptsUs = audioFramesQueued * 1_000_000L / sampleRate
            encoder.queueInputBuffer(index, 0, size, ptsUs, 0)
            audioFramesQueued += size / bytesPerFrame
            audioOffset += size
            drain(encoder, isVideo = false, endOfStream = false)
        }
    }

    private fun dequeueInput(encoder: MediaCodec, isVideo: Boolean): Int {
        var waits = 0
        while (true) {
            val index = encoder.dequeueInputBuffer(TIMEOUT_US)
            if (index >= 0) return index
            drain(encoder, isVideo, endOfStream = false)
            waits++
            check(waits < MAX_WAITS) { "The encoder stopped accepting input" }
        }
    }

    /** Drains available output; true once the encoder signalled end of stream. */
    private fun drain(encoder: MediaCodec, isVideo: Boolean, endOfStream: Boolean): Boolean {
        val info = MediaCodec.BufferInfo()
        val timeoutUs = if (endOfStream) TIMEOUT_US else 0L
        while (true) {
            val status = encoder.dequeueOutputBuffer(info, timeoutUs)
            when {
                status == MediaCodec.INFO_TRY_AGAIN_LATER -> return false
                status == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED ->
                    onOutputFormatChanged(encoder, isVideo)
                status >= 0 -> {
                    val output = checkNotNull(encoder.getOutputBuffer(status)) {
                        "Missing encoder output buffer"
                    }
                    val config = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                    if (info.size > 0 && !config) {
                        val data = ByteArray(info.size)
                        output.position(info.offset)
                        output.limit(info.offset + info.size)
                        output.get(data)
                        writeSample(isVideo, data, info.presentationTimeUs, info.flags)
                    }
                    val done = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                    encoder.releaseOutputBuffer(status, false)
                    if (done) return true
                }
                else -> return false
            }
        }
    }

    private fun onOutputFormatChanged(encoder: MediaCodec, isVideo: Boolean) {
        val muxer = checkNotNull(muxer) { "The muxer is not ready" }
        val format = encoder.outputFormat
        if (isVideo) {
            if (videoTrack < 0) videoTrack = muxer.addTrack(format)
        } else if (audioTrack < 0) {
            audioTrack = muxer.addTrack(format)
        }
        if (!muxerStarted && videoTrack >= 0 && audioTrack >= 0) {
            muxer.start()
            muxerStarted = true
            // Samples produced before both tracks existed waited in memory.
            while (pendingSamples.isNotEmpty()) {
                val sample = pendingSamples.removeFirst()
                writeSample(
                    sample.isVideo,
                    sample.data,
                    sample.presentationTimeUs,
                    sample.flags,
                )
            }
        }
    }

    private fun writeSample(
        isVideo: Boolean,
        data: ByteArray,
        presentationTimeUs: Long,
        flags: Int,
    ) {
        if (!muxerStarted) {
            pendingSamples.addLast(EncodedSample(isVideo, data, presentationTimeUs, flags))
            return
        }
        val track = if (isVideo) videoTrack else audioTrack
        check(track >= 0) { "The encoder track is missing" }
        val info = MediaCodec.BufferInfo().apply {
            // The muxer reads the key frame flag to mark sync samples; the end
            // of stream flag does not belong to a data sample.
            set(0, data.size, presentationTimeUs, flags and MediaCodec.BUFFER_FLAG_KEY_FRAME)
        }
        checkNotNull(muxer).writeSampleData(track, ByteBuffer.wrap(data), info)
    }

    private fun finishInternal() {
        val video = checkNotNull(videoEncoder) { "The video encoder is not ready" }
        val audio = checkNotNull(audioEncoder) { "The audio encoder is not ready" }
        // Feed any audio the per-frame slices left over.
        feedAudio(audio, pcm.size - audioOffset)
        val videoIndex = dequeueInput(video, isVideo = true)
        video.queueInputBuffer(
            videoIndex,
            0,
            0,
            videoFrameIndex * 1_000_000L / fps,
            MediaCodec.BUFFER_FLAG_END_OF_STREAM,
        )
        val audioIndex = dequeueInput(audio, isVideo = false)
        audio.queueInputBuffer(
            audioIndex,
            0,
            0,
            audioFramesQueued * 1_000_000L / sampleRate,
            MediaCodec.BUFFER_FLAG_END_OF_STREAM,
        )
        drainToEnd(video, isVideo = true)
        drainToEnd(audio, isVideo = false)
        check(muxerStarted) { "The encoders produced no tracks" }
        val muxer = checkNotNull(muxer)
        // Stopping finalizes the MP4; a failure here must reach the caller
        // instead of leaving a truncated file.
        muxerStarted = false
        muxer.stop()
        release()
    }

    private fun drainToEnd(encoder: MediaCodec, isVideo: Boolean) {
        var waits = 0
        while (!drain(encoder, isVideo, endOfStream = true)) {
            waits++
            check(waits < MAX_WAITS) { "The encoder did not finish" }
        }
    }

    private fun release() {
        if (released) return
        released = true
        pendingSamples.clear()
        releaseCodec(videoEncoder)
        videoEncoder = null
        releaseCodec(audioEncoder)
        audioEncoder = null
        val current = muxer
        current?.let {
            if (muxerStarted) {
                try {
                    it.stop()
                } catch (_: Exception) {
                    // The muxer never received valid tracks; the file is dropped.
                }
            }
            try {
                it.release()
            } catch (_: Exception) {
                // Already released.
            }
        }
        muxer = null
    }

    private fun releaseCodec(codec: MediaCodec?) {
        if (codec == null) return
        try {
            codec.stop()
        } catch (_: IllegalStateException) {
            // The codec never started; nothing to stop.
        }
        try {
            codec.release()
        } catch (_: IllegalStateException) {
            // Already released.
        }
    }

    /** Bytes of audio one video frame carries, aligned to whole PCM frames. */
    private fun bytesPerVideoFrame(): Int {
        val raw = sampleRate * audioChannels * BYTES_PER_SAMPLE / fps
        return raw - raw % bytesPerFrame
    }

    private companion object {
        const val BYTES_PER_SAMPLE = 2
        const val TIMEOUT_US = 10_000L
        const val MAX_WAITS = 1_000
    }
}
