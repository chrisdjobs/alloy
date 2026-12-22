package com.dynamjobs.alloy

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.nio.ByteBuffer

/**
 * Encodes raw 16-bit PCM into an AAC track inside an M4A container.
 *
 * Android ships AAC encoders but no MP3 encoder, so audio segments that have
 * to be re-encoded (every format that is not an MP3) travel as AAC in M4A.
 * The encode streams buffers straight into the muxer; the muxer needs a real
 * file, so the result is written into the cache and read back once.
 */
internal object M4aEncoder {
    private const val TIMEOUT_US = 10_000L
    private const val BYTES_PER_SAMPLE = 2

    /** M4A bytes of [pcm], or null when the encoder produced no audio. */
    fun encode(
        pcm: ByteArray,
        sampleRate: Int,
        channels: Int,
        bitrate: Int,
        cacheDir: File,
    ): ByteArray? {
        require(pcm.isNotEmpty()) { "PCM is empty" }
        require(sampleRate > 0 && channels > 0 && bitrate > 0) {
            "Invalid audio format"
        }
        val frameBytes = channels * BYTES_PER_SAMPLE
        val output = File(cacheDir, "alloy_share_${System.nanoTime()}.m4a")
        val format = MediaFormat.createAudioFormat(
            MediaFormat.MIMETYPE_AUDIO_AAC,
            sampleRate,
            channels,
        ).apply {
            setInteger(MediaFormat.KEY_BIT_RATE, bitrate)
            setInteger(
                MediaFormat.KEY_AAC_PROFILE,
                MediaCodecInfo.CodecProfileLevel.AACObjectLC,
            )
        }
        val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        val muxer = MediaMuxer(
            output.absolutePath,
            MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4,
        )
        var trackIndex = -1
        var muxerStarted = false
        var muxerStopped = false
        try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()
            val bufferInfo = MediaCodec.BufferInfo()
            var offset = 0
            var samplesQueued = 0L
            var inputDone = false
            var outputDone = false
            while (!outputDone) {
                if (!inputDone) {
                    val inIndex = codec.dequeueInputBuffer(TIMEOUT_US)
                    if (inIndex >= 0) {
                        val buffer = codec.getInputBuffer(inIndex)!!
                        buffer.clear()
                        val remaining = pcm.size - offset
                        val ptsUs = samplesQueued * 1_000_000L / sampleRate
                        if (remaining <= 0) {
                            codec.queueInputBuffer(
                                inIndex,
                                0,
                                0,
                                ptsUs,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                            )
                            inputDone = true
                        } else {
                            val capacity = buffer.capacity() / frameBytes * frameBytes
                            check(capacity > 0) { "AAC input buffer is too small" }
                            val size = minOf(remaining, capacity)
                            buffer.put(pcm, offset, size)
                            codec.queueInputBuffer(inIndex, 0, size, ptsUs, 0)
                            offset += size
                            samplesQueued += size / frameBytes
                        }
                    }
                }
                val outIndex = codec.dequeueOutputBuffer(bufferInfo, TIMEOUT_US)
                if (outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    check(!muxerStarted) { "Audio format changed twice" }
                    trackIndex = muxer.addTrack(codec.outputFormat)
                    muxer.start()
                    muxerStarted = true
                } else if (outIndex >= 0) {
                    val config = bufferInfo.flags and
                        MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
                    val size = bufferInfo.size
                    if (size > 0 && !config) {
                        val buffer = codec.getOutputBuffer(outIndex)!!
                        buffer.position(bufferInfo.offset)
                        buffer.limit(bufferInfo.offset + size)
                        val data = ByteArray(size)
                        buffer.get(data)
                        val sampleInfo = MediaCodec.BufferInfo()
                        sampleInfo.set(
                            0,
                            size,
                            bufferInfo.presentationTimeUs,
                            bufferInfo.flags,
                        )
                        muxer.writeSampleData(
                            trackIndex,
                            ByteBuffer.wrap(data),
                            sampleInfo,
                        )
                    }
                    if (bufferInfo.flags and
                        MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                    ) {
                        outputDone = true
                    }
                    codec.releaseOutputBuffer(outIndex, false)
                }
            }
            if (!muxerStarted) return null
            // Stopping writes the index; the file is unreadable before it.
            muxer.stop()
            muxerStopped = true
            return output.readBytes().takeIf { it.isNotEmpty() }
        } finally {
            try {
                codec.stop()
            } catch (_: IllegalStateException) {
                // The codec never started; nothing to stop.
            }
            codec.release()
            try {
                if (muxerStarted && !muxerStopped) muxer.stop()
            } catch (_: IllegalStateException) {
                // The muxer never started; nothing to stop.
            }
            muxer.release()
            output.delete()
        }
    }
}
