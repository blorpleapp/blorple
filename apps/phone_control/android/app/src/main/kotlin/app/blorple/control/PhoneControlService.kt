package app.blorple.control

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.Base64
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo
import app.blorple.shared.AppLauncher
import io.flutter.plugin.common.MethodCall
import java.io.ByteArrayOutputStream
import kotlin.coroutines.resume
import kotlin.math.abs
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext

/**
 * Reads the screen and acts on it for one task the user started.
 *
 * It does nothing between tasks. The limits here (apps it never touches, no
 * passwords, no action on a screen that has changed) hold whatever the model or
 * the Dart side asks for.
 */
class PhoneControlService : AccessibilityService() {
    companion object {
        @Volatile
        var instance: PhoneControlService? = null
            private set

        private const val MAX_ELEMENTS = 110
        private const val MAX_NODES = 2500
        private const val MAX_LABEL = 160
        private const val IMAGE_EDGE = 1024

        /** How long the pointer takes to a control before it is touched. */
        private const val MARK_MILLIS = Mascot.GLIDE_MILLIS + 40L
        private const val SLOW_MARK_MILLIS = 1400L

        /** Never acted on, whatever the caller sends. */
        private val ALWAYS_BLOCKED = setOf(
            "com.android.settings",
            "com.android.permissioncontroller",
            "com.google.android.permissioncontroller",
            "com.android.packageinstaller",
            "com.google.android.packageinstaller",
            "com.android.vending",
            "com.android.systemui",
            // Its answers would come back to the model as instructions.
            "app.blorple.android",
        )
    }

    private class Reading(
        val id: Long,
        val pkg: String,
        val nodes: List<AccessibilityNodeInfo>,
        val labels: List<String>,
        val bounds: List<Rect>,
    )

    private var overlay: PhoneControlOverlay? = null
    private var blocked: Set<String> = emptySet()
    private var reading: Reading? = null
    private var nextReading = 1L
    private var markMillis = MARK_MILLIS

    @Volatile
    private var lastEventAt = 0L

    @Volatile
    private var lastTouchAt = 0L

    private val screenOff = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (overlay != null) PhoneControlHandler.emit("stopped", "locked")
        }
    }

    override fun onServiceConnected() {
        instance = this
        listen(false)
        registerReceiver(screenOff, IntentFilter(Intent.ACTION_SCREEN_OFF))
        PhoneControlHandler.emit("connected")
    }

    override fun onUnbind(intent: Intent?): Boolean {
        close()
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        close()
        super.onDestroy()
    }

    private fun close() {
        if (instance !== this) return
        instance = null
        try {
            unregisterReceiver(screenOff)
        } catch (_: IllegalArgumentException) {
            // Not registered.
        }
        overlay?.remove()
        overlay = null
        reading = null
        BlorpleHold.release(this, "task")
        PhoneControlHandler.emit("stopped", "off")
    }

    override fun onInterrupt() = Unit

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType == AccessibilityEvent.TYPE_WINDOWS_CHANGED) {
            // The bar itself causes these too, so they say nothing about the app.
            val keyboard = windows.firstOrNull {
                it.type == AccessibilityWindowInfo.TYPE_INPUT_METHOD
            }
            overlay?.stayAbove(keyboard?.let { Rect().also(it::getBoundsInScreen).top })
            return
        }
        if (event?.packageName != packageName) lastEventAt = SystemClock.elapsedRealtime()
    }

    /** Events are only wanted while a task runs, to know when a screen settles. */
    private fun listen(active: Boolean) {
        serviceInfo = serviceInfo?.apply {
            eventTypes = if (active) {
                AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                    AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                    AccessibilityEvent.TYPE_WINDOWS_CHANGED
            } else {
                0
            }
        }
    }

    // Session

    fun beginSession(blocked: Set<String>, labels: Map<String, String>, slow: Boolean) {
        this.blocked = blocked
        markMillis = if (slow) SLOW_MARK_MILLIS else MARK_MILLIS
        reading = null
        overlay?.remove()
        listen(true)
        BlorpleHold.keep(this, "task")
        // The touch that started the task is no reason to pause it.
        lastTouchAt = SystemClock.uptimeMillis()
        overlay = PhoneControlOverlay(
            this,
            labels,
            onStop = { PhoneControlHandler.emit("stopped", "button") },
            onSaid = { PhoneControlHandler.emit("said", it) },
            onOutsideTouch = { at ->
                // Our own touches arrive here as well. Android reports even a
                // click made through accessibility as a touch outside the bar.
                // They can arrive late, so the time they happened counts.
                if (abs(at - lastTouchAt) > 900) {
                    PhoneControlHandler.emit("touched")
                }
            },
        ).also { it.show() }
    }

    fun endSession(text: String?, ok: Boolean) {
        reading = null
        listen(false)
        BlorpleHold.release(this, "task")
        val shown = overlay ?: return
        overlay = null
        if (text.isNullOrBlank()) shown.remove() else shown.finish(text, ok)
    }

    fun showStatus(text: String) {
        overlay?.status(text)
    }

    /** Shows a question the user answers in words. */
    fun askInWords(text: String) {
        overlay?.askInWords(text)
    }

    /**
     * Waits for a tap on one of [answers]. Returns its index, or -1 if the task ended.
     * The control the question is [about] is outlined and left uncovered.
     */
    suspend fun ask(text: String, answers: List<String>, about: Int?): Int {
        val shown = overlay ?: return -1
        val control = about?.let { reading?.nodes?.getOrNull(it) }
            ?.takeIf { it.refresh() }
            ?.let { Rect().also(it::getBoundsInScreen) }
        return suspendCancellableCoroutine { done ->
            shown.ask(text, answers, control) {
                // The second tap of a double tap would land outside the bar.
                lastTouchAt = SystemClock.uptimeMillis()
                if (done.isActive) done.resume(it)
            }
        }
    }

    // Reading

    suspend fun installedApps(): List<Map<String, String>> = withContext(Dispatchers.IO) {
        AppLauncher.apps(this@PhoneControlService)
    }

    private fun labelOf(pkg: String): String = try {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
    } catch (_: PackageManager.NameNotFoundException) {
        pkg
    }

    private fun homePackage(): String? = packageManager.resolveActivity(
        Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME),
        PackageManager.MATCH_DEFAULT_ONLY,
    )?.activityInfo?.packageName

    private fun isBlocked(pkg: String) =
        pkg == packageName || pkg in ALWAYS_BLOCKED || pkg in blocked

    /**
     * The window a touch would reach. Blorple's own bar and the keyboard are
     * skipped; the lock screen and the notification shade count as a (blocked)
     * app. Right after a switch Android may have no window for a moment.
     */
    private suspend fun frontRoot(): AccessibilityNodeInfo {
        repeat(12) {
            val open = windows.filter {
                it.type == AccessibilityWindowInfo.TYPE_APPLICATION && !it.isInPictureInPictureMode
            }
            val system = windows.firstOrNull {
                it.type == AccessibilityWindowInfo.TYPE_SYSTEM && it.isActive
            }
            val front = system ?: open.firstOrNull { it.isFocused } ?: open.maxByOrNull { it.layer }
            val root = front?.root
            if (root?.packageName != null) return root
            delay(150)
        }
        throw PhoneControlException("NO_SCREEN", "The screen cannot be read right now.")
    }

    /** True when every app on screen may be seen, also in split screen. */
    private fun onlyAllowedAppsVisible() = windows
        .filter { it.type == AccessibilityWindowInfo.TYPE_APPLICATION }
        .all { window -> window.root?.packageName?.toString()?.let { !isBlocked(it) } == true }

    suspend fun readScreen(withImage: Boolean): Map<String, Any?> {
        settle()
        val root = frontRoot()
        val pkg = root.packageName.toString()
        val base = mapOf(
            "package" to pkg,
            "app" to labelOf(pkg),
            "home" to (pkg == homePackage()),
        )
        // The contents of a blocked app, and the widgets on the home screen,
        // never leave this method.
        if (isBlocked(pkg) || pkg == homePackage()) {
            reading = null
            return base + mapOf(
                "id" to 0L,
                "blocked" to isBlocked(pkg),
                "elements" to emptyList<Any>(),
            )
        }
        val found = withContext(Dispatchers.Default) { collect(root) }
        val id = nextReading++
        reading = Reading(
            id,
            pkg,
            found.map { it.node },
            found.map { it.label },
            found.map { it.bounds },
        )
        val secret = found.any { it.password }
        return base + mapOf(
            "id" to id,
            "blocked" to false,
            "elements" to found.map { it.toMap() },
            // A picture would show what the list leaves out.
            "image" to if (withImage && !secret && onlyAllowedAppsVisible()) screenshot() else null,
        )
    }

    private class Found(
        val node: AccessibilityNodeInfo,
        val label: String,
        val role: String,
        val bounds: Rect,
        val password: Boolean,
    ) {
        fun toMap(): Map<String, Any?> = mapOf(
            "role" to role,
            "label" to label,
            "hint" to node.hintText?.toString()?.take(MAX_LABEL),
            "name" to node.viewIdResourceName?.substringAfter(":id/")?.take(60),
            "password" to password,
            "checked" to if (node.isCheckable) node.isChecked else null,
            "focused" to node.isFocused,
            "enabled" to node.isEnabled,
        )
    }

    private fun collect(root: AccessibilityNodeInfo): List<Found> {
        val out = ArrayList<Found>()
        var seen = 0
        fun walk(node: AccessibilityNodeInfo, insideControl: Boolean) {
            if (seen++ > MAX_NODES || out.size >= MAX_ELEMENTS || !node.isVisibleToUser) return
            val control = node.isClickable || node.isCheckable || node.isEditable || node.isLongClickable
            val own = ownText(node)
            val role = when {
                node.isEditable -> "field"
                node.isCheckable -> "switch"
                control -> "button"
                node.isScrollable -> "list"
                own.isNotEmpty() && !insideControl -> "text"
                else -> null
            }
            if (role != null) {
                val bounds = Rect().also { node.getBoundsInScreen(it) }
                if (bounds.width() > 1 && bounds.height() > 1) {
                    val label = when {
                        node.isPassword -> ""
                        control && own.isEmpty() -> childText(node)
                        else -> own
                    }
                    out += Found(node, label.take(MAX_LABEL), role, bounds, node.isPassword)
                }
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { walk(it, insideControl || control) }
            }
        }
        walk(root, false)
        return out
    }

    private fun ownText(node: AccessibilityNodeInfo): String {
        if (node.isPassword) return ""
        val text = node.text?.toString()?.trim().orEmpty()
        return text.ifEmpty { node.contentDescription?.toString()?.trim().orEmpty() }
    }

    private fun childText(node: AccessibilityNodeInfo): String {
        val parts = LinkedHashSet<String>()
        fun walk(current: AccessibilityNodeInfo, depth: Int) {
            for (i in 0 until current.childCount) {
                val child = current.getChild(i) ?: continue
                if (child.isPassword) continue
                ownText(child).takeIf { it.isNotEmpty() }?.let(parts::add)
                if (depth < 5 && parts.size < 6) walk(child, depth + 1)
            }
        }
        walk(node, 0)
        return parts.joinToString(", ")
    }

    private suspend fun screenshot(): String? {
        // The model should see the app, not the pointer in front of it.
        overlay?.mascot?.alpha = 0f
        delay(60)
        val bitmap = suspendCancellableCoroutine<Bitmap?> { done ->
            takeScreenshot(
                Display.DEFAULT_DISPLAY,
                mainExecutor,
                object : TakeScreenshotCallback {
                    override fun onSuccess(shot: ScreenshotResult) {
                        val hardware = Bitmap.wrapHardwareBuffer(shot.hardwareBuffer, shot.colorSpace)
                        val copy = hardware?.copy(Bitmap.Config.ARGB_8888, false)
                        shot.hardwareBuffer.close()
                        if (done.isActive) done.resume(copy)
                    }

                    override fun onFailure(errorCode: Int) {
                        if (done.isActive) done.resume(null)
                    }
                },
            )
        }
        overlay?.mascot?.alpha = 1f
        if (bitmap == null) return null
        return withContext(Dispatchers.Default) {
            val scale = IMAGE_EDGE.toFloat() / maxOf(bitmap.width, bitmap.height)
            val small = Bitmap.createScaledBitmap(
                bitmap,
                (bitmap.width * scale).toInt().coerceAtLeast(1),
                (bitmap.height * scale).toInt().coerceAtLeast(1),
                true,
            )
            val bytes = ByteArrayOutputStream()
            small.compress(Bitmap.CompressFormat.JPEG, 70, bytes)
            Base64.encodeToString(bytes.toByteArray(), Base64.NO_WRAP)
        }
    }

    // Acting

    /** Waits until the screen has been quiet for a moment, or for 2.5 seconds. */
    private suspend fun settle() {
        val start = SystemClock.elapsedRealtime()
        while (SystemClock.elapsedRealtime() - start < 2500) {
            if (SystemClock.elapsedRealtime() - lastEventAt > 300) return
            delay(60)
        }
    }

    private suspend fun requireAllowedFront(expected: String? = null): AccessibilityNodeInfo {
        val root = frontRoot()
        val pkg = root.packageName.toString()
        if (isBlocked(pkg)) {
            throw PhoneControlException("BLOCKED", "${labelOf(pkg)} is off limits.")
        }
        if (expected != null && pkg != expected) throw changed()
        return root
    }

    private fun changed() =
        PhoneControlException("CHANGED", "The screen changed. Look at it again.")

    /** The control the caller means, if it is still where and what it was. */
    private fun target(read: Reading, index: Int): AccessibilityNodeInfo {
        val node = read.nodes.getOrNull(index)
            ?: throw PhoneControlException("NO_ELEMENT", "There is no such control.")
        if (!node.refresh() || !node.isVisibleToUser) throw changed()
        val now = Rect().also { node.getBoundsInScreen(it) }
        val label = ownText(node).ifEmpty { childText(node) }.take(MAX_LABEL)
        val before = read.bounds[index]
        val moved = kotlin.math.abs(now.centerX() - before.centerX()) > 40 ||
            kotlin.math.abs(now.centerY() - before.centerY()) > 40
        if (moved || (!node.isPassword && !node.isEditable && label != read.labels[index])) {
            throw changed()
        }
        return node
    }

    suspend fun act(call: MethodCall): Any {
        if (overlay == null) throw PhoneControlException("ENDED", "The task has ended.")
        when (call.argument<String>("type")) {
            "open" -> return open(
                call.argument<String>("package").orEmpty(),
                call.argument<String>("search").orEmpty(),
            )
            "home" -> {
                global(GLOBAL_ACTION_HOME)
                return true
            }
            "back" -> {
                // Back is how a task leaves a screen it may not touch.
                global(GLOBAL_ACTION_BACK)
                return true
            }
        }
        val read = reading ?: throw changed()
        if (call.argument<Number>("screen")?.toLong() != read.id) throw changed()
        requireAllowedFront(read.pkg)
        val index = call.argument<Int>("element")
        when (call.argument<String>("type")) {
            "tap" -> tap(target(read, index ?: -1), long = false)
            "hold" -> tap(target(read, index ?: -1), long = true)
            "type" -> type(
                target(read, index ?: -1),
                call.argument<String>("text").orEmpty(),
                call.argument<Boolean>("submit") == true,
            )
            "scroll" -> scroll(
                index?.let { target(read, it) },
                call.argument<String>("direction") ?: "down",
            )
            else -> throw PhoneControlException("UNKNOWN", "Unknown action.")
        }
        lastEventAt = SystemClock.elapsedRealtime()
        return true
    }

    private suspend fun open(pkg: String, search: String): String {
        if (isBlocked(pkg)) throw PhoneControlException("BLOCKED", "${labelOf(pkg)} is off limits.")
        val outcome = AppLauncher.open(this, pkg, search)
        if (outcome == "none") throw PhoneControlException("NO_APP", "That app cannot be opened.")
        waitForFront(pkg)
        lastEventAt = SystemClock.elapsedRealtime()
        return outcome
    }

    /** An app can take seconds to start; read before that, the old one is still in front. */
    private suspend fun waitForFront(pkg: String) {
        repeat(40) {
            val front = windows.firstOrNull {
                it.type == AccessibilityWindowInfo.TYPE_APPLICATION && it.isFocused
            }
            if (front?.root?.packageName == pkg) return
            delay(150)
        }
    }

    private fun global(action: Int) {
        if (!performGlobalAction(action)) {
            throw PhoneControlException("FAILED", "Android refused that action.")
        }
        lastEventAt = SystemClock.elapsedRealtime()
    }

    /** Outlines a control long enough to be seen before it is touched. */
    private suspend fun point(at: Rect) {
        overlay?.makeRoomFor(at)
        overlay?.mark(at, markMillis + 350)
        delay(markMillis)
    }

    private suspend fun tap(node: AccessibilityNodeInfo, long: Boolean) {
        val at = Rect().also { node.getBoundsInScreen(it) }
        point(at)
        val owner = generateSequence(node) { it.parent }.take(4)
            .firstOrNull { if (long) it.isLongClickable else it.isClickable }
        val action = if (long) {
            AccessibilityNodeInfo.ACTION_LONG_CLICK
        } else {
            AccessibilityNodeInfo.ACTION_CLICK
        }
        overlay?.mascot?.tap(long)
        lastTouchAt = SystemClock.uptimeMillis()
        if (owner?.performAction(action) == true) return
        val x = at.centerX().toFloat()
        val y = at.centerY().toFloat()
        gesture(Path().apply { moveTo(x, y) }, if (long) 650 else 60, at.centerX(), at.centerY())
    }

    private suspend fun type(node: AccessibilityNodeInfo, text: String, submit: Boolean) {
        if (node.isPassword) {
            throw PhoneControlException("PASSWORD", "Passwords are for the user to type.")
        }
        if (!node.isEditable) throw PhoneControlException("NO_FIELD", "That is not a text field.")
        val at = Rect().also { node.getBoundsInScreen(it) }
        point(at)
        overlay?.mascot?.tap()
        node.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        lastTouchAt = SystemClock.uptimeMillis()
        node.performAction(AccessibilityNodeInfo.ACTION_CLICK)
        delay(250)
        // Tapping a search box may open another one that takes the text.
        val field = findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
            ?.takeIf { it.isEditable && it.packageName == node.packageName } ?: node
        if (field.isPassword) {
            throw PhoneControlException("PASSWORD", "Passwords are for the user to type.")
        }
        val value = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        if (!field.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, value)) {
            throw PhoneControlException("NO_FIELD", "This field does not take text.")
        }
        if (!submit) return
        delay(150)
        if (!field.performAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_IME_ENTER.id)) {
            throw PhoneControlException("NO_ENTER", "The text is there, but Enter did not work.")
        }
    }

    private suspend fun scroll(list: AccessibilityNodeInfo?, direction: String) {
        val forward = direction == "down" || direction == "right"
        if (list != null && list.isScrollable) {
            val action = if (forward) {
                AccessibilityNodeInfo.ACTION_SCROLL_FORWARD
            } else {
                AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD
            }
            val at = Rect().also { list.getBoundsInScreen(it) }
            // The finger goes the other way than the list.
            val along = if (forward) -.25f else .25f
            val sideways = direction == "left" || direction == "right"
            val dx = if (sideways) at.width() * along else 0f
            val dy = if (sideways) 0f else at.height() * along
            overlay?.mascot?.swipe(
                at.exactCenterX() - dx, at.exactCenterY() - dy,
                at.exactCenterX() + dx, at.exactCenterY() + dy,
            )
            if (list.performAction(action)) return
            throw PhoneControlException("END", "It does not scroll further that way.")
        }
        val w = resources.displayMetrics.widthPixels.toFloat()
        val h = resources.displayMetrics.heightPixels.toFloat()
        val path = Path()
        when (direction) {
            "up" -> { path.moveTo(w / 2, h * .35f); path.lineTo(w / 2, h * .75f) }
            "left" -> { path.moveTo(w * .2f, h / 2); path.lineTo(w * .8f, h / 2) }
            "right" -> { path.moveTo(w * .8f, h / 2); path.lineTo(w * .2f, h / 2) }
            else -> { path.moveTo(w / 2, h * .75f); path.lineTo(w / 2, h * .35f) }
        }
        gesture(path, 320, (w / 2).toInt(), (h / 2).toInt())
    }

    private suspend fun gesture(path: Path, millis: Long, x: Int, y: Int) {
        // A touch must never land on Blorple's own bar (it could press Allow),
        // nor on a keyboard or system window above the app.
        val spot = Rect(x, y, x + 1, y + 1)
        overlay?.makeRoomFor(spot)
        delay(80)
        val covered = windows.any {
            val over = Rect().also(it::getBoundsInScreen)
            over.contains(x, y) && (
                it.type == AccessibilityWindowInfo.TYPE_INPUT_METHOD ||
                    it.type == AccessibilityWindowInfo.TYPE_SYSTEM
                )
        }
        if (covered || overlay?.covers(spot) == true) {
            throw PhoneControlException("COVERED", "Something is in front of that.")
        }
        lastTouchAt = SystemClock.uptimeMillis()
        val ok = suspendCancellableCoroutine<Boolean> { done ->
            val sent = dispatchGesture(
                GestureDescription.Builder()
                    .addStroke(GestureDescription.StrokeDescription(path, 0, millis))
                    .build(),
                object : GestureResultCallback() {
                    override fun onCompleted(description: GestureDescription?) {
                        if (done.isActive) done.resume(true)
                    }

                    override fun onCancelled(description: GestureDescription?) {
                        if (done.isActive) done.resume(false)
                    }
                },
                null,
            )
            if (!sent && done.isActive) done.resume(false)
        }
        lastTouchAt = SystemClock.uptimeMillis()
        if (!ok) throw PhoneControlException("FAILED", "The touch was interrupted.")
    }
}
