package app.blorple.control

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Sets the wake word up: permission, a few recordings, and the choices. */
class WakeHandler(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val store = WakeStore(activity)
    private val work = Executors.newSingleThreadExecutor()
    private val recordings = mutableListOf<ShortArray>()

    /** The last one that sounded different from [recordings]. */
    private var different: ShortArray? = null
    private var asking: MethodChannel.Result? = null

    @Volatile
    private var recording = false

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "state" -> result.success(state())
            "allow" -> allow(result)
            "begin" -> {
                work.execute { startOver() }
                WakeService.resting = true
                result.success(null)
            }
            "record" -> work.execute {
                val outcome = try {
                    record()
                } catch (_: Exception) {
                    "busy"
                }
                activity.runOnUiThread {
                    result.success(mapOf("outcome" to outcome, "count" to recordings.size))
                }
            }
            "learn" -> work.execute {
                store.voice = WakeVoice.learn(recordings)
                startOver()
                store.words = call.argument<String>("words").orEmpty()
                store.on = true
                activity.runOnUiThread {
                    done()
                    result.success(state())
                }
            }
            // Leaves everything as it was before "begin".
            "leave" -> {
                recording = false
                work.execute { startOver() }
                done()
                result.success(null)
            }
            "set" -> {
                call.argument<Boolean>("on")?.let { store.on = it }
                call.argument<Int>("ease")?.let { store.ease = it }
                call.argument<Boolean>("whenLocked")?.let { store.whenLocked = it }
                WakeService.sync(activity)
                result.success(state())
            }
            "forget" -> {
                store.on = false
                store.voice = null
                WakeService.sync(activity)
                result.success(state())
            }
            else -> result.notImplemented()
        }
    }

    private fun startOver() {
        recordings.clear()
        different = null
    }

    private fun done() {
        WakeService.resting = false
        WakeService.sync(activity)
    }

    fun close() {
        recording = false
        WakeService.resting = false
        work.shutdown()
    }

    private fun state() = mapOf(
        "on" to store.on,
        "trained" to store.isTrained,
        "words" to store.words,
        "ease" to store.ease,
        "whenLocked" to store.whenLocked,
    )

    private fun allow(result: MethodChannel.Result) {
        if (mayRecord(activity)) return result.success(true)
        if (asking != null) return result.success(false)
        asking = result
        val wanted = mutableListOf(Manifest.permission.RECORD_AUDIO)
        // For the note that says it listens, with its button to turn that off.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            wanted += Manifest.permission.POST_NOTIFICATIONS
        }
        activity.requestPermissions(wanted.toTypedArray(), REQUEST)
    }

    fun onPermissions(requestCode: Int): Boolean {
        if (requestCode != REQUEST) return false
        asking?.success(
            activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
                PackageManager.PERMISSION_GRANTED,
        )
        asking = null
        return true
    }

    /** Records until the user has said it and is quiet again. */
    private fun record(): String {
        val sound = ShortArray(SAMPLE_RATE * MOST_SECONDS)
        var size = 0
        val utterance = Utterance()
        val microphone = openMicrophone()
        recording = true
        try {
            microphone.startRecording()
            while (recording && size < sound.size && !utterance.ended) {
                val read = microphone.read(sound, size, minOf(1280, sound.size - size))
                if (read <= 0) return "busy"
                utterance.add(sound.copyOfRange(size, size + read))
                size += read
            }
        } finally {
            microphone.release()
        }
        if (!recording) return "busy"
        recording = false
        if (!utterance.heard) return "quiet"
        val spoken = WakeVoice.spoken(sound.copyOf(size)) ?: return "short"
        // Nobody says it that slowly: this was noise.
        if (spoken.size > SAMPLE_RATE * 3) return "quiet"
        if (recordings.isNotEmpty() && !same(spoken, recordings)) {
            val before = different
            different = spoken
            // When two in a row are alike, the first one was the odd one out.
            if (recordings.size > 1 || before == null || !same(spoken, listOf(before))) {
                return "different"
            }
            recordings[0] = before
        }
        different = null
        recordings += spoken
        return "ok"
    }

    private fun same(sound: ShortArray, others: List<ShortArray>): Boolean {
        val heard = ArrayList<SoundFrame>()
        SoundFrames().add(sound) { heard += it }
        return WakeVoice.learn(others).distance(heard) <= SAME
    }

    private companion object {
        const val REQUEST = 7411
        const val MOST_SECONDS = 5

        /** Recordings further apart than this are not the same words. */
        const val SAME = .5f
    }
}
