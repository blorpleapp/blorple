package app.blorple.control

import java.io.DataInputStream
import java.io.DataOutputStream
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/** Sound is 16 kHz, one channel, 16 bits everywhere here. */
const val SAMPLE_RATE = 16_000

private const val HOP = 160
private const val WINDOW = 400
private const val FFT = 512
private const val BANDS = 32
private const val SHAPES = 13

/**
 * A room at night. Microphones that are just starting or cancel noise deliver
 * pure silence, against which any room would sound loud.
 */
private const val HUSH = 1e-3f

/** One hundredth of a second of sound: its [shape] and how loud it is. */
class SoundFrame(val shape: FloatArray, val loudness: Float)

/**
 * Turns sound into frames that say how it sounds and little about how loud or
 * how far away it is: each band is compared with its own recent past (PCEN).
 */
class SoundFrames {
    private companion object {
        val window = FloatArray(WINDOW) {
            (.5 - .5 * cos(2 * PI * it / (WINDOW - 1))).toFloat()
        }

        /** Triangles from 120 to 7000 Hz, as wide as the ear hears them. */
        val bands: Array<FloatArray> = run {
            fun mel(hz: Double) = 2595 * log10(1 + hz / 700)
            fun hz(mel: Double) = 700 * (10.0.pow(mel / 2595) - 1)
            val from = mel(120.0)
            val step = (mel(7000.0) - from) / (BANDS + 1)
            val edges = DoubleArray(BANDS + 2) { hz(from + it * step) }
            Array(BANDS) { band ->
                FloatArray(FFT / 2 + 1) { bin ->
                    val f = bin * SAMPLE_RATE.toDouble() / FFT
                    val up = (f - edges[band]) / (edges[band + 1] - edges[band])
                    val down = (edges[band + 2] - f) / (edges[band + 2] - edges[band + 1])
                    max(0.0, min(up, down)).toFloat()
                }
            }
        }

        val cosines = Array(SHAPES) { shape ->
            FloatArray(BANDS) { band ->
                (sqrt(2.0 / BANDS) * cos(PI * (shape + 1) * (band + .5) / BANDS)).toFloat()
            }
        }
        val twiddleCos = FloatArray(FFT / 2) { cos(2 * PI * it / FFT).toFloat() }
        val twiddleSin = FloatArray(FFT / 2) { -sin(2 * PI * it / FFT).toFloat() }
        val ROOT_TWO = sqrt(2f)
    }

    private val held = FloatArray(WINDOW)
    private var filled = 0
    private val smooth = FloatArray(BANDS)
    private var frames = 0
    private val real = FloatArray(FFT)
    private val imaginary = FloatArray(FFT)
    private val energy = FloatArray(BANDS)
    private val level = FloatArray(BANDS)

    fun add(sound: ShortArray, count: Int = sound.size, onFrame: (SoundFrame) -> Unit) {
        for (i in 0 until count) {
            held[filled++] = sound[i] / 32768f
            if (filled < WINDOW) continue
            onFrame(frame())
            held.copyInto(held, 0, HOP, WINDOW)
            filled = WINDOW - HOP
        }
    }

    private fun frame(): SoundFrame {
        for (i in 0 until FFT) {
            real[i] = if (i < WINDOW) held[i] * window[i] else 0f
            imaginary[i] = 0f
        }
        transform()
        var total = 0f
        for (band in 0 until BANDS) {
            val weights = bands[band]
            var sum = 0f
            for (bin in weights.indices) {
                val weight = weights[bin]
                if (weight > 0f) {
                    sum += weight * (real[bin] * real[bin] + imaginary[bin] * imaginary[bin])
                }
            }
            energy[band] = sum
            total += sum
        }
        // The first moments set the level fast, later ones slowly.
        val pace = max(.025f, 1f / (frames + 1))
        frames++
        for (band in 0 until BANDS) {
            smooth[band] += pace * (energy[band] - smooth[band])
            level[band] = sqrt(energy[band] / (1e-9f + smooth[band]).pow(.98f) + 2f) - ROOT_TWO
        }
        val shape = FloatArray(SHAPES) { shape ->
            var sum = 0f
            for (band in 0 until BANDS) sum += cosines[shape][band] * level[band]
            sum
        }
        return SoundFrame(shape, ln(total + HUSH))
    }

    /** A Fourier transform in place. */
    private fun transform() {
        var j = 0
        for (i in 1 until FFT) {
            var bit = FFT shr 1
            while (j and bit != 0) {
                j = j xor bit
                bit = bit shr 1
            }
            j = j or bit
            if (i < j) real[i] = real[j].also { real[j] = real[i] }
        }
        var size = 2
        while (size <= FFT) {
            val half = size / 2
            val stride = FFT / size
            for (start in 0 until FFT step size) {
                for (k in 0 until half) {
                    val c = twiddleCos[k * stride]
                    val s = twiddleSin[k * stride]
                    val a = start + k
                    val b = a + half
                    val re = real[b] * c - imaginary[b] * s
                    val im = real[b] * s + imaginary[b] * c
                    real[b] = real[a] - re
                    imaginary[b] = imaginary[a] - im
                    real[a] += re
                    imaginary[a] += im
                }
            }
            size *= 2
        }
    }
}

/** Notices, while it is recorded, when something was said and has ended. */
class Utterance {
    private val frames = SoundFrames()
    private val loudness = ArrayList<Float>()

    /** Something was said, long enough to be a word. */
    var heard = false
        private set

    /** It is quiet again after that. */
    var ended = false
        private set

    fun add(sound: ShortArray) {
        frames.add(sound) { loudness += it.loudness }
        if (loudness.isEmpty()) return
        // Above the background, and near the loudest part: the background may
        // have become louder meanwhile.
        val loud = max(loudness.min() + 3.5f, loudness.max() - 6.5f)
        heard = loudness.count { it > loud } >= 25
        ended = heard && loudness.size - 1 - loudness.indexOfLast { it > loud } >= 70
    }
}

/** How one recording of the wake word sounds: a row of numbers per frame. */
class SoundPattern private constructor(val rows: Array<FloatArray>) {
    val size get() = rows.size

    /**
     * How differently this pattern sounds from the part of [heard] that is most
     * like it: 0 is the same, 1 has nothing in common. The part may be spoken
     * up to twice as fast or slow.
     */
    fun distanceTo(heard: SoundPattern): Float {
        val m = heard.size
        var cost = FloatArray(m)
        var steps = FloatArray(m)
        var nextCost = FloatArray(m)
        var nextSteps = FloatArray(m)
        for ((i, row) in rows.withIndex()) {
            for (j in 0 until m) {
                val here = 1f - dot(row, heard.rows[j])
                if (i == 0) {
                    nextCost[j] = here
                    nextSteps[j] = 1f
                    continue
                }
                var best = Float.MAX_VALUE
                var bestCost = 0f
                var bestSteps = 1f
                fun from(at: Int, extra: Float) {
                    if (at < 0) return
                    val mean = cost[at] / steps[at] + extra
                    if (mean < best) {
                        best = mean
                        bestCost = cost[at]
                        bestSteps = steps[at]
                    }
                }
                from(j - 1, 0f)
                from(j - 2, .02f)
                from(j, .05f)
                nextCost[j] = bestCost + here
                nextSteps[j] = bestSteps + 1
            }
            cost = nextCost.also { nextCost = cost }
            steps = nextSteps.also { nextSteps = steps }
        }
        return (0 until m).minOf { cost[it] / steps[it] }
    }

    fun write(out: DataOutputStream) {
        out.writeShort(size)
        for (row in rows) for (value in row) out.writeFloat(value)
    }

    companion object {
        private fun dot(a: FloatArray, b: FloatArray): Float {
            var sum = 0f
            for (i in a.indices) sum += a[i] * b[i]
            return sum
        }

        /** Shapes and how they change, without what all frames have in common. */
        fun of(frames: List<SoundFrame>): SoundPattern {
            val n = frames.size
            fun shape(at: Int) = frames[at.coerceIn(0, n - 1)].shape
            val rows = Array(n) { t ->
                FloatArray(SHAPES * 2) { i ->
                    if (i < SHAPES) {
                        shape(t)[i]
                    } else {
                        val k = i - SHAPES
                        .15f * (2 * (shape(t + 2)[k] - shape(t - 2)[k]) +
                            shape(t + 1)[k] - shape(t - 1)[k])
                    }
                }
            }
            for (i in 0 until SHAPES * 2) {
                var sum = 0f
                for (row in rows) sum += row[i]
                val mean = sum / n
                for (row in rows) row[i] -= mean
            }
            for (row in rows) {
                val length = sqrt(dot(row, row)) + 1e-6f
                for (i in row.indices) row[i] /= length
            }
            return SoundPattern(rows)
        }

        fun read(from: DataInputStream) = SoundPattern(
            Array(from.readUnsignedShort()) { FloatArray(SHAPES * 2) { from.readFloat() } },
        )
    }
}

/**
 * The wake word as the user says it, learned from a few recordings of it. Only
 * the patterns are kept, never the recordings.
 */
class WakeVoice(private val patterns: List<SoundPattern>) {
    val longest = patterns.maxOf { it.size }

    /** How far the end of [frames] is from the wake word. */
    fun distance(frames: List<SoundFrame>): Float {
        val nearest = patterns.map { pattern ->
            val span = min(frames.size, pattern.size * 13 / 10)
            if (span < pattern.size / 2) return Float.MAX_VALUE
            pattern.distanceTo(SoundPattern.of(frames.subList(frames.size - span, frames.size)))
        }.sorted()
        return nearest.take(NEAREST).average().toFloat()
    }

    fun write(out: DataOutputStream) {
        out.writeInt(FORMAT)
        out.writeByte(patterns.size)
        patterns.forEach { it.write(out) }
    }

    companion object {
        private const val FORMAT = 1
        private const val NEAREST = 3

        fun read(from: DataInputStream): WakeVoice? {
            if (from.readInt() != FORMAT) return null
            return WakeVoice(List(from.readUnsignedByte()) { SoundPattern.read(from) })
        }

        /** The spoken part of a recording, or null when there is hardly any. */
        fun spoken(recording: ShortArray): ShortArray? {
            val frames = ArrayList<SoundFrame>()
            SoundFrames().add(recording) { frames += it }
            if (frames.isEmpty()) return null
            val loud = frames.maxOf { it.loudness } - 6.5f
            val from = frames.indexOfFirst { it.loudness > loud }
            val to = frames.indexOfLast { it.loudness > loud }
            if (to - from < SHORTEST) return null
            return recording.copyOfRange(
                max(0, from * HOP - HOP * 2),
                min(recording.size, to * HOP + WINDOW + HOP * 2),
            )
        }

        /** Frames; anything shorter is heard in all kinds of speech. */
        private const val SHORTEST = 45

        /** Learns from recordings that [spoken] accepted. */
        fun learn(recordings: List<ShortArray>): WakeVoice = WakeVoice(
            recordings.flatMap { sound ->
                listOf(sound, acrossTheRoom(sound)).map { heard ->
                    val frames = ArrayList<SoundFrame>()
                    SoundFrames().add(heard) { frames += it }
                    SoundPattern.of(frames)
                }
            },
        )

        /** [sound] as it arrives from a few metres away: with echo and noise. */
        fun acrossTheRoom(
            sound: ShortArray,
            echoSeconds: Float = .45f,
            noise: Float = .25f,
            seed: Int = 1,
        ): ShortArray {
            val random = java.util.Random(seed.toLong())
            // Sparse echoes sound like a room and are quick to add up.
            val echoes = List(400) {
                val at = random.nextFloat() * echoSeconds
                val strength = random.nextGaussian() * exp(-6.9 * at / echoSeconds) * 1.1
                (at * SAMPLE_RATE).toInt() to strength.toFloat()
            }
            val out = FloatArray(sound.size + SAMPLE_RATE / 10) { sound.getOrElse(it) { 0 }.toFloat() }
            for ((at, strength) in echoes) {
                for (i in at until min(out.size, sound.size + at)) out[i] += sound[i - at] * strength
            }
            val level = sqrt(out.sumOf { (it * it).toDouble() } / out.size).toFloat()
            val peak = out.maxOf { abs(it) } + 1f
            var hum = 0f
            return ShortArray(out.size) {
                hum = .9f * hum + random.nextGaussian().toFloat() * .4f
                ((out[it] + hum * level * noise) * 12_000f / peak).toInt()
                    .coerceIn(-32768, 32767).toShort()
            }
        }
    }
}

/**
 * Listens for the wake word in a stream of sound. A higher [ease] hears it more
 * often, also when it was something else.
 */
class WakeWord(private val voice: WakeVoice, private val ease: Float = 0f) {
    private val frames = SoundFrames()
    private val recent = ArrayDeque<SoundFrame>()
    private var quiet = 0f
    private var count = 0
    private var lastLoud = -1_000
    private var deafUntil = WARM_UP

    /** How far the last sound was from being taken for the wake word. */
    var missedBy = 1f
        private set

    /** True when the wake word has just been said. */
    fun hear(sound: ShortArray, size: Int = sound.size): Boolean {
        var heard = false
        frames.add(sound, size) { frame ->
            if (count == 0) quiet = frame.loudness
            // The background: follows silence at once and speech only slowly.
            quiet += (frame.loudness - quiet) * if (frame.loudness < quiet) .2f else .002f
            count++
            if (frame.loudness > quiet + LOUDER) lastLoud = count
            recent += frame
            if (recent.size > voice.longest * 13 / 10 + 1) recent.removeFirst()
            val worthIt = count - lastLoud < 40 && count % EVERY == 0 && count >= deafUntil
            if (worthIt) {
                val heardAs = recent.toList()
                val clear = heardAs.maxOf { it.loudness } - quiet
                missedBy = voice.distance(heardAs) - limit(clear) - ease
                if (missedBy < 0) {
                    heard = true
                    deafUntil = count + 150
                }
            }
        }
        return heard
    }

    private companion object {
        /**
         * Echo and noise make every sound less like the recordings, so a voice
         * that hardly stands out from the background needs a wider limit.
         */
        fun limit(clear: Float) = (.60f - .025f * clear).coerceIn(.32f, .47f)

        const val WARM_UP = 60
        const val EVERY = 8
        const val LOUDER = 1f
    }
}
