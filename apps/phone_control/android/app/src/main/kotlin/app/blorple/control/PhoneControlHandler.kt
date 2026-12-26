package app.blorple.control

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.util.Log
import app.blorple.shared.AppLauncher
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/** Connects the Dart side of phone control to [PhoneControlService]. */
object PhoneControlHandler {
    private const val CHANNEL = "blorple_control/phone"
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private var channel: MethodChannel? = null
    private var messenger: BinaryMessenger? = null

    fun attach(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        this.messenger = messenger
        channel = MethodChannel(messenger, CHANNEL).also { created ->
            created.setMethodCallHandler { call, result -> handle(app, call, result) }
        }
        // A new engine means the Dart task that drove a session is gone.
        PhoneControlService.instance?.endSession(null, ok = false)
    }

    /** The app was closed, and with it the Dart task that drove a session. */
    fun detach(messenger: BinaryMessenger) {
        if (this.messenger !== messenger) return
        this.messenger = null
        channel = null
        PhoneControlService.instance?.endSession(null, ok = false)
    }

    private var task: String? = null

    /** Hands a spoken task to Dart, and opens the app when it is not running. */
    fun giveTask(context: Context, said: String) {
        task = said
        if (channel != null) return emit("task")
        context.startActivity(
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    /** Ends the task, also one that Dart has not begun. */
    fun dropTask(why: String) {
        task = null
        emit("stopped", why)
    }

    /** Tells Dart about something that happened outside a method call. */
    fun emit(event: String, text: String? = null) {
        scope.launch { channel?.invokeMethod(event, text) }
    }

    private fun handle(context: Context, call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isOn" -> {
                result.success(PhoneControlService.instance != null)
                return
            }
            "takeTask" -> {
                result.success(task)
                task = null
                return
            }
            "openSettings" -> {
                openSettings(context)
                result.success(null)
                return
            }
            "openAppInfo" -> {
                context.startActivity(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        android.net.Uri.parse("package:${context.packageName}"),
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                result.success(null)
                return
            }
        }
        val service = PhoneControlService.instance
        if (call.method == "turnOff") {
            service?.disableSelf()
            result.success(null)
            return
        }
        if (service == null) {
            result.error("OFF", "Phone control is off in Android settings.", null)
            return
        }
        scope.launch {
            try {
                // The channel cannot carry Unit, which calls without an answer return.
                result.success(run(service, call).takeUnless { it == Unit })
            } catch (e: PhoneControlException) {
                result.error(e.code, e.message, null)
            } catch (e: Exception) {
                Log.w("PhoneControl", "${call.method} failed", e)
                result.error("FAILED", "Phone control failed (${call.method}: ${e.javaClass.simpleName}).", null)
            }
        }
    }

    private suspend fun run(service: PhoneControlService, call: MethodCall): Any? =
        when (call.method) {
            "begin" -> service.beginSession(
                blocked = call.argument<List<String>>("blocked").orEmpty().toSet(),
                labels = call.argument<Map<String, String>>("labels").orEmpty(),
                slow = call.argument<Boolean>("slow") == true,
            )
            "end" -> service.endSession(
                call.argument("text"),
                ok = call.argument<Boolean>("ok") == true,
            )
            "apps" -> service.installedApps()
            "usualApp" -> AppLauncher.usual(service, call.argument<String>("kind").orEmpty())
            "read" -> service.readScreen(call.argument<Boolean>("image") == true)
            "act" -> service.act(call)
            "say" -> service.showStatus(call.argument<String>("text").orEmpty())
            "askInWords" -> service.askInWords(call.argument<String>("text").orEmpty())
            "ask" -> service.ask(
                call.argument<String>("text").orEmpty(),
                call.argument<List<String>>("answers").orEmpty(),
                call.argument<Int>("about"),
            )
            else -> throw PhoneControlException("UNKNOWN", "Unknown call")
        }

    private fun openSettings(context: Context) {
        val name = ComponentName(context, PhoneControlService::class.java)
        val direct = Intent("android.settings.ACCESSIBILITY_DETAILS_SETTINGS")
            .putExtra(Intent.EXTRA_COMPONENT_NAME, name.flattenToString())
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(direct)
        } catch (_: Exception) {
            // Only some phones let an app open its own switch.
            context.startActivity(
                Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        }
    }
}

class PhoneControlException(val code: String, message: String) : Exception(message)
