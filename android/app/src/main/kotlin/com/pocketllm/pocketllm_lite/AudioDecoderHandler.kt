package com.pocketllm.pocketllm_lite

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.roundToInt

/**
 * Turns any recording this phone can play into the 16 kHz mono 16-bit WAV that
 * speech models read. The sound goes straight to disk, so a recording of hours
 * needs no more memory than one of seconds.
 */
class AudioDecoderHandler(private val cacheDirectory: File) : MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val cancelled: MutableSet<String> = ConcurrentHashMap.newKeySet()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<String>("id")
        when (call.method) {
            "decode" -> {
                val path = call.argument<String>("path")
                if (id == null || path == null) {
                    result.error("AUDIO_INPUT", "A recording is required", null)
                    return
                }
                worker.execute { decode(id, path, result) }
            }
            "cancel" -> {
                if (id != null) cancelled.add(id)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun dispose() {
        worker.shutdownNow()
    }

    private fun decode(id: String, path: String, result: MethodChannel.Result) {
        val out = File(cacheDirectory, "speech_${System.nanoTime()}.wav")
        try {
            SpeechWavWriter(out).use { writer -> read(id, path, writer) }
            main.post { result.success(out.absolutePath) }
        } catch (error: Throwable) {
            out.delete()
            val code = (error as? AudioProblem)?.code ?: "AUDIO_BROKEN"
            main.post { result.error(code, error.message, null) }
        } finally {
            cancelled.remove(id)
        }
    }

    private fun read(id: String, path: String, writer: SpeechWavWriter) {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            extractor.setDataSource(path)
            if (extractor.trackCount == 0) {
                throw AudioProblem("AUDIO_BROKEN", "The recording could not be read")
            }
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                    ?.startsWith("audio/") == true
            } ?: throw AudioProblem("AUDIO_NO_TRACK", "There is no sound in this file")
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
            if (format.containsKey(MediaFormat.KEY_DURATION) &&
                format.getLong(MediaFormat.KEY_DURATION) > MAX_SECONDS * 1_000_000L
            ) {
                throw AudioProblem("AUDIO_TOO_LONG", "The recording is too long")
            }
            val decoder = try {
                MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!).also {
                    codec = it
                    it.configure(format, null, null, 0)
                    it.start()
                }
            } catch (error: Exception) {
                throw AudioProblem("AUDIO_NO_CODEC", "This phone cannot play this kind of file")
            }
            writer.use(format)
            val info = MediaCodec.BufferInfo()
            var fed = false
            var idle = 0
            while (true) {
                if (id in cancelled || Thread.currentThread().isInterrupted) {
                    throw AudioProblem("AUDIO_CANCELLED", "Stopped")
                }
                if (!fed) {
                    val index = decoder.dequeueInputBuffer(WAIT_US)
                    if (index >= 0) {
                        val size = extractor.readSampleData(decoder.getInputBuffer(index)!!, 0)
                        if (size < 0) {
                            decoder.queueInputBuffer(
                                index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                            )
                            fed = true
                        } else {
                            decoder.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }
                val index = decoder.dequeueOutputBuffer(info, WAIT_US)
                if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    writer.use(decoder.outputFormat)
                } else if (index >= 0) {
                    idle = 0
                    if (info.size > 0) {
                        val buffer = decoder.getOutputBuffer(index)!!
                        buffer.position(info.offset)
                        buffer.limit(info.offset + info.size)
                        writer.write(buffer)
                    }
                    decoder.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                } else if (fed && ++idle > 500) {
                    // A broken file can leave a decoder waiting for ever.
                    throw AudioProblem("AUDIO_BROKEN", "The recording could not be read")
                }
            }
        } finally {
            codec?.release()
            extractor.release()
        }
    }

    private class AudioProblem(val code: String, message: String) : Exception(message)

    /** Mixes to mono, brings to 16 kHz and writes. */
    private class SpeechWavWriter(private val file: File) : AutoCloseable {
        private val out = BufferedOutputStream(FileOutputStream(file), 1 shl 16)
        private var rate = SPEECH_RATE
        private var channels = 1
        private var isFloat = false
        private var written = 0L

        private var previous = 0f
        private var position = 0.0
        private var smooth = 1f
        private var low1 = 0f
        private var low2 = 0f

        init {
            out.write(ByteArray(HEADER))
        }

        fun use(format: MediaFormat) {
            rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT).coerceAtLeast(1)
            isFloat = format.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                format.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT
            // What lies above half the new rate would fold back as noise.
            smooth = if (rate <= SPEECH_RATE) {
                1f
            } else {
                (1 - exp(-2 * PI * CUTOFF_HZ / rate)).toFloat()
            }
        }

        fun write(buffer: ByteBuffer) {
            buffer.order(ByteOrder.nativeOrder())
            val step = rate.toDouble() / SPEECH_RATE
            val frame = channels * if (isFloat) 4 else 2
            while (buffer.remaining() >= frame) {
                var sum = 0f
                repeat(channels) {
                    sum += if (isFloat) buffer.float else buffer.short / 32768f
                }
                low1 += smooth * (sum / channels - low1)
                low2 += smooth * (low1 - low2)
                while (position < 1) {
                    put(previous + (low2 - previous) * position.toFloat())
                    position += step
                }
                position -= 1
                previous = low2
            }
        }

        private fun put(sample: Float) {
            val value = (sample * 32767).roundToInt().coerceIn(-32768, 32767)
            out.write(value and 0xff)
            out.write(value shr 8 and 0xff)
            if (++written > MAX_SECONDS * SPEECH_RATE) {
                throw AudioProblem("AUDIO_TOO_LONG", "The recording is too long")
            }
        }

        override fun close() {
            out.close()
            val data = (written * 2).toInt()
            val header = ByteBuffer.allocate(HEADER).order(ByteOrder.LITTLE_ENDIAN)
                .put("RIFF".toByteArray()).putInt(HEADER - 8 + data)
                .put("WAVEfmt ".toByteArray()).putInt(16)
                .putShort(1).putShort(1)
                .putInt(SPEECH_RATE).putInt(SPEECH_RATE * 2)
                .putShort(2).putShort(16)
                .put("data".toByteArray()).putInt(data)
            RandomAccessFile(file, "rw").use { it.write(header.array()) }
        }
    }

    private companion object {
        const val SPEECH_RATE = 16000
        const val CUTOFF_HZ = 7000.0
        const val HEADER = 44
        const val WAIT_US = 10_000L
        const val MAX_SECONDS = 4L * 3600
    }
}
