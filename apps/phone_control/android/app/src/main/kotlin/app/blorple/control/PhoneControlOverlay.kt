package app.blorple.control

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.InsetDrawable
import android.graphics.drawable.LayerDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.os.SystemClock
import android.text.InputFilter
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeInfo
import android.view.animation.OvershootInterpolator
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import kotlin.math.PI
import kotlin.math.sin

/**
 * What the user sees over other apps while a task runs: the glow around the
 * screen, the pointer, and a bar with what is happening, Pause, Stop, a way to
 * add an instruction, and the questions only the user may answer.
 *
 * The user's touches are held back while Blorple works. They go through while
 * it is paused, asks something, or has ended.
 *
 * It is white on near-black whatever the app below looks like. Every state has
 * its own sign and words, never only a colour, and text follows Android's font
 * size.
 */
@SuppressLint("ViewConstructor")
class PhoneControlOverlay(
    private val context: Context,
    private val labels: Map<String, String>,
    private val onStop: () -> Unit,
    private val onSaid: (String) -> Unit,
    private val onPaused: (Boolean) -> Unit,
) {
    private val windows = context.getSystemService(WindowManager::class.java)
    private val density = context.resources.displayMetrics.density
    private val bigText = context.resources.configuration.fontScale > 1.25f
    private val sign = StateSign(context)
    private val message = text(16f)
    private val detail = text(15f)
    private val tell = SignButton(Glyph.KEYBOARD) { openInput() }
    private val pause = SignButton(Glyph.PAUSE) { setPaused(!paused) }
    private val stop = SignButton(Glyph.STOP) { stopNow() }
    private val answers = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
    private val input = EditText(context)
    private val bar = Bar(context)
    private val outline = outlineView()
    private val hideOutline = Runnable { outline.visibility = View.GONE }

    private val glow = EdgeGlow(context, windows) {
        // The screen is taken. Show where to get it back.
        pause.nudge()
    }

    /** Set by Pause and Stop. Nothing may be touched from that moment on. */
    @Volatile
    var halted = false
        private set
    private var paused = false

    /** Paused only while an instruction is typed. */
    private var typing = false

    /** Shows where the task is on the screen. */
    val mascot = Mascot(context, windows)
    private var answer: ((Int) -> Unit)? = null
    private var atTop = true
    private var shown = false
    private var keyboardHeight = 0
    private var askedAt = 0L

    /** What Blorple is doing, shown again after a question is answered. */
    private var step = label("starting", "Starting")

    private fun dp(value: Int) = (value * density).toInt()

    private fun label(key: String, fallback: String) = labels[key] ?: fallback

    private inner class Bar(context: Context) : LinearLayout(context) {
        override fun dispatchTouchEvent(event: MotionEvent): Boolean {
            // Refuse touches that passed through another app's window.
            if (event.flags and MotionEvent.FLAG_WINDOW_IS_OBSCURED != 0) return true
            return super.dispatchTouchEvent(event)
        }
    }

    private enum class State { WORKING, LISTENING, PAUSED, ASKING, DONE, FAILED }

    /** A small sign for what is going on. It moves only while Blorple works. */
    private class StateSign(context: Context) : View(context) {
        private val line = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        private val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE }
        private val letter = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(24, 24, 27)
            textAlign = Paint.Align.CENTER
            typeface = Typeface.DEFAULT_BOLD
        }
        private val tick = Path()
        private var phase = 0f

        // Follows Android's "Remove animations": it then stands still.
        private val turn = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 1600
            repeatCount = ValueAnimator.INFINITE
            addUpdateListener {
                phase = it.animatedValue as Float
                invalidate()
            }
        }

        var state = State.WORKING
            set(value) {
                field = value
                val moves = (value == State.WORKING || value == State.LISTENING) &&
                    ValueAnimator.areAnimatorsEnabled()
                if (moves && !turn.isStarted) turn.start()
                if (!moves) turn.cancel()
                invalidate()
            }

        init {
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        }

        override fun onDetachedFromWindow() {
            turn.cancel()
            super.onDetachedFromWindow()
        }

        override fun onDraw(canvas: Canvas) {
            val c = width / 2f
            val r = c * .8f
            line.color = if (state == State.DONE) letter.color else Color.WHITE
            if (state == State.WORKING) {
                line.strokeWidth = c * .2f
                line.alpha = 90
                canvas.drawCircle(c, c, r, line)
                line.alpha = 255
                canvas.drawArc(c - r, c - r, c + r, c + r, phase * 360f - 90f, 100f, false, line)
                return
            }
            canvas.drawCircle(c, c, r, fill)
            if (state == State.LISTENING) {
                // A voice: bars that rise and fall.
                line.color = letter.color
                line.strokeWidth = c * .16f
                for (i in -1..1) {
                    val wave = sin((phase + i * .3f) * 2 * PI).toFloat()
                    val half = r * (.3f + .16f * wave + if (i == 0) .1f else 0f)
                    canvas.drawLine(c + i * r * .4f, c - half, c + i * r * .4f, c + half, line)
                }
                return
            }
            if (state == State.PAUSED) {
                line.color = letter.color
                line.strokeWidth = c * .22f
                for (x in listOf(c - r * .28f, c + r * .28f)) {
                    canvas.drawLine(x, c - r * .34f, x, c + r * .34f, line)
                }
                return
            }
            if (state == State.DONE) {
                line.strokeWidth = c * .2f
                tick.rewind()
                tick.moveTo(c - r * .42f, c + r * .02f)
                tick.lineTo(c - r * .08f, c + r * .36f)
                tick.lineTo(c + r * .46f, c - r * .32f)
                canvas.drawPath(tick, line)
                return
            }
            letter.textSize = r * 1.35f
            val y = c - (letter.ascent() + letter.descent()) / 2
            canvas.drawText(if (state == State.ASKING) "?" else "!", c, y, letter)
        }
    }

    private enum class Glyph { KEYBOARD, PAUSE, PLAY, STOP }

    /** A round button with a sign. Its words are for screen readers. */
    private inner class SignButton(sign: Glyph, onTap: () -> Unit) : View(context) {
        private val back = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.rgb(63, 63, 70) }
        private val line = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = dp(2).toFloat()
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        private val triangle = Path()

        var glyph = sign
            set(value) {
                field = value
                contentDescription = name(value)
                invalidate()
            }

        init {
            contentDescription = name(sign)
            background = ripple(null)
            role(this)
            setOnClickListener {
                performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                onTap()
            }
        }

        private fun name(glyph: Glyph) = when (glyph) {
            Glyph.KEYBOARD -> label("tell", "New instruction")
            Glyph.PAUSE -> label("pause", "Pause")
            Glyph.PLAY -> label("resume", "Continue")
            Glyph.STOP -> label("stop", "Stop")
        }

        /** Draws the eye to this button. */
        fun nudge() {
            performHapticFeedback(HapticFeedbackConstants.REJECT)
            if (!ValueAnimator.areAnimatorsEnabled()) return
            animate().cancel()
            scaleX = 1.35f
            scaleY = 1.35f
            animate().scaleX(1f).scaleY(1f)
                .setInterpolator(OvershootInterpolator(3f)).setDuration(420)
        }

        override fun onDraw(canvas: Canvas) {
            val x = width / 2f
            val y = height / 2f
            if (glyph != Glyph.KEYBOARD) {
                canvas.drawCircle(x, y, dp(18).toFloat(), back)
                line.strokeWidth = dp(5) / 2f
                val s = dp(5).toFloat()
                when (glyph) {
                    Glyph.STOP -> {
                        canvas.drawLine(x - s, y - s, x + s, y + s, line)
                        canvas.drawLine(x + s, y - s, x - s, y + s, line)
                    }
                    Glyph.PLAY -> {
                        triangle.rewind()
                        triangle.moveTo(x - s * .7f, y - s * 1.2f)
                        triangle.lineTo(x + s * 1.2f, y)
                        triangle.lineTo(x - s * .7f, y + s * 1.2f)
                        triangle.close()
                        canvas.drawPath(triangle, line)
                    }
                    else -> for (at in listOf(x - s * .8f, x + s * .8f)) {
                        canvas.drawLine(at, y - s * 1.1f, at, y + s * 1.1f, line)
                    }
                }
                return
            }
            val w = dp(11).toFloat()
            val h = dp(8).toFloat()
            canvas.drawRoundRect(x - w, y - h, x + w, y + h, dp(3).toFloat(), dp(3).toFloat(), line)
            for (i in -1..1) canvas.drawPoint(x + i * w * .55f, y - h * .35f, line)
            canvas.drawLine(x - w * .45f, y + h * .4f, x + w * .45f, y + h * .4f, line)
        }
    }

    private val params = WindowManager.LayoutParams(
        WindowManager.LayoutParams.MATCH_PARENT,
        WindowManager.LayoutParams.WRAP_CONTENT,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
        PixelFormat.TRANSLUCENT,
    ).apply {
        gravity = Gravity.TOP
        y = dp(40)
        title = "Blorple"
    }

    private val outlineParams = WindowManager.LayoutParams(
        1,
        1,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
        PixelFormat.TRANSLUCENT,
    ).apply {
        gravity = Gravity.TOP or Gravity.LEFT
        layoutInDisplayCutoutMode =
            WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
    }

    init {
        bar.orientation = LinearLayout.VERTICAL
        bar.setPadding(dp(16), dp(10), dp(10), dp(10))
        bar.background = GradientDrawable().apply {
            setColor(Color.rgb(24, 24, 27))
            // Keeps the edge visible over a black app.
            setStroke(dp(1), Color.rgb(113, 113, 122))
            cornerRadius = dp(28).toFloat()
        }
        // One stop for a screen reader, which reads new steps and questions.
        val words = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
            addView(message)
            addView(detail, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(8) })
        }
        detail.apply {
            setPadding(dp(12), dp(8), dp(12), dp(8))
            background = GradientDrawable().apply {
                setColor(Color.rgb(63, 63, 70))
                cornerRadius = dp(14).toFloat()
            }
            visibility = View.GONE
        }
        input.apply {
            setTextColor(Color.WHITE)
            setHintTextColor(Color.LTGRAY)
            textSize = 16f
            hint = label("tell", "New instruction")
            filters = arrayOf(InputFilter.LengthFilter(500))
            imeOptions = EditorInfo.IME_ACTION_SEND
            setSingleLine()
            minHeight = dp(52)
            visibility = View.GONE
            setOnEditorActionListener { _, action, _ ->
                if (action == EditorInfo.IME_ACTION_SEND) submit()
                true
            }
        }
        val top = LinearLayout(context).apply { gravity = Gravity.CENTER_VERTICAL }
        top.addView(
            sign,
            LinearLayout.LayoutParams(dp(26), dp(26)).apply { marginEnd = dp(12) },
        )
        // A long question scrolls instead of pushing the buttons off the screen.
        val scroller = object : ScrollView(context) {
            override fun onMeasure(width: Int, height: Int) {
                val most = resources.displayMetrics.heightPixels * 2 / 5
                super.onMeasure(
                    width,
                    MeasureSpec.makeMeasureSpec(most, MeasureSpec.AT_MOST),
                )
            }
        }.apply { addView(words) }
        top.addView(scroller, LinearLayout.LayoutParams(0, -2, 1f))
        bar.addView(top, LinearLayout.LayoutParams(-1, -2))
        // Large text needs the whole width; the buttons go below it.
        val buttons = if (bigText) LinearLayout(context).apply { gravity = Gravity.END } else top
        for (one in listOf(tell, pause, stop)) {
            buttons.addView(one, LinearLayout.LayoutParams(dp(48), dp(48)))
        }
        if (bigText) bar.addView(buttons, LinearLayout.LayoutParams(-1, -2))
        bar.addView(input, LinearLayout.LayoutParams(-1, -2))
        bar.addView(answers, LinearLayout.LayoutParams(-1, -2))
    }

    private fun text(size: Float) = TextView(context).apply {
        setTextColor(Color.WHITE)
        textSize = size
    }

    private fun ripple(shape: GradientDrawable?): RippleDrawable {
        val mask = GradientDrawable().apply {
            setColor(Color.WHITE)
            cornerRadius = dp(26).toFloat()
        }
        return RippleDrawable(ColorStateList.valueOf(Color.argb(90, 161, 161, 170)), shape, mask)
    }

    private fun role(view: View) {
        view.isClickable = true
        view.isFocusable = true
        view.accessibilityDelegate = object : View.AccessibilityDelegate() {
            override fun onInitializeAccessibilityNodeInfo(host: View, info: AccessibilityNodeInfo) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.className = "android.widget.Button"
            }
        }
    }

    private fun button(title: String, filled: Boolean, onTap: () -> Unit) = text(16f).apply {
        text = title
        gravity = Gravity.CENTER
        typeface = Typeface.create(Typeface.DEFAULT, 500, false)
        minHeight = dp(48)
        minWidth = dp(64)
        setPadding(dp(18), dp(8), dp(18), dp(8))
        setTextColor(if (filled) Color.BLACK else Color.WHITE)
        background = ripple(
            GradientDrawable().apply {
                setColor(if (filled) Color.WHITE else Color.rgb(63, 63, 70))
                cornerRadius = dp(26).toFloat()
            },
        )
        role(this)
        setOnClickListener { onTap() }
    }

    fun show() {
        shown = true
        params.width = context.resources.displayMetrics.widthPixels - dp(10) * 2
        bar.accessibilityPaneTitle = "Blorple"
        // In this order: the bar and its questions stay above everything else.
        glow.show()
        windows.addView(outline, outlineParams)
        mascot.show()
        windows.addView(bar, params)
        idle()
    }

    /** Lets one touch of Blorple's own through to the app below. */
    fun letThrough(open: Boolean) {
        glow.blocksTouches = !open && sign.state == State.WORKING
    }

    /** Takes everything that moves out of the way of a picture of the app. */
    fun hideForPicture(hide: Boolean) {
        glow.visibility = if (hide) View.INVISIBLE else View.VISIBLE
        mascot.visibility = glow.visibility
    }

    private fun state(now: State) {
        sign.state = now
        mascot.visibility = View.VISIBLE
        glow.active = now == State.WORKING || now == State.LISTENING
        glow.blocksTouches = now == State.WORKING
        // A screen that goes off ends the task, and a model can take a while.
        bar.keepScreenOn = glow.active || now == State.ASKING
    }

    /** Hands the phone to the user, or back to Blorple. */
    private fun setPaused(on: Boolean) {
        paused = on
        halted = on
        if (!on) typing = false
        pause.glyph = if (on) Glyph.PLAY else Glyph.PAUSE
        hideOutline.run()
        idle()
        onPaused(on)
    }

    /** Hands the task over while the user says something. */
    fun pauseForVoice() {
        if (!paused) typing = true
        setPaused(true)
    }

    /** An instruction from the user, typed or spoken. */
    fun say(said: String) {
        step = said
        onSaid(said)
        if (paused) setPaused(false) else idle()
    }

    /** Goes on as before when nothing was said. */
    fun resumeAfterVoice() {
        if (typing) setPaused(false) else idle()
    }

    private fun stopNow() {
        // Only a last word is left, and the cross closes it.
        if (sign.state == State.DONE || sign.state == State.FAILED) return remove()
        halted = true
        stop.isEnabled = false
        hideOutline.run()
        glow.active = false
        glow.blocksTouches = false
        onStop()
        // The task answers with a last word. If it cannot, nothing stays here.
        bar.postDelayed({
            if (sign.state != State.DONE && sign.state != State.FAILED) remove()
        }, 2500)
    }

    private fun idle() {
        answers.removeAllViews()
        detail.visibility = View.GONE
        message.text = if (paused) label("paused", "Paused") else step
        message.textSize = 16f
        message.maxLines = 4
        buttons(View.VISIBLE)
        state(if (paused) State.PAUSED else State.WORKING)
    }

    /** Waits for the user's words. Only the cross is there, to take it back. */
    fun listen(prompt: String) {
        mascot.performHapticFeedback(HapticFeedbackConstants.CONFIRM)
        heard(prompt)
        message.textSize = 19f
    }

    /** Shows what was understood so far. */
    fun heard(words: String) {
        answers.removeAllViews()
        detail.visibility = View.GONE
        message.text = words
        buttons(View.GONE)
        stop.visibility = View.VISIBLE
        state(State.LISTENING)
    }

    /** The user's words are a task now, which begins in a moment. */
    fun begin(task: String) {
        heard(task)
        state(State.WORKING)
    }

    /** How loud the user speaks, from 0 to 1. The pointer grows with it. */
    fun level(loud: Float) {
        mascot.loud = loud
    }

    /** Says what the user has to do first, and leaves the screen to them. */
    fun waitFor(text: String) {
        question(text)
        // It would sit on the keys of the lock screen.
        mascot.visibility = View.INVISIBLE
    }

    private fun buttons(visibility: Int) {
        tell.visibility = visibility
        pause.visibility = visibility
        stop.visibility = visibility
    }

    /** Large words, no field button, and room for full-width answers. */
    private fun question(text: String) {
        closeInput()
        val parts = text.split("\n\n", limit = 2)
        message.text = parts[0]
        message.textSize = 19f
        message.maxLines = Int.MAX_VALUE
        detail.text = parts.getOrNull(1).orEmpty()
        detail.visibility = if (parts.size > 1) View.VISIBLE else View.GONE
        buttons(View.GONE)
        stop.visibility = View.VISIBLE
        state(State.ASKING)
        answers.removeAllViews()
        // A question is for the user, so the screen reader goes to it.
        message.post {
            message.performAccessibilityAction(
                AccessibilityNodeInfo.AccessibilityAction.ACTION_ACCESSIBILITY_FOCUS.id,
                null,
            )
        }
    }

    private fun addAnswer(title: String, filled: Boolean, onTap: () -> Unit) {
        answers.addView(
            button(title, filled, onTap).apply { minHeight = dp(52) },
            LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(8) },
        )
    }

    fun status(text: String) {
        step = text
        if (answer != null) return
        // An instruction being typed keeps its buttons.
        if (paused) return
        if (sign.state == State.WORKING) message.text = text else idle()
    }

    fun ask(text: String, choices: List<String>, about: Rect?, onAnswer: (Int) -> Unit) {
        answer?.invoke(-1)
        answer = onAnswer
        askedAt = SystemClock.uptimeMillis()
        question(text)
        choices.forEachIndexed { index, title ->
            // No choice stands out, unless there is only one.
            addAnswer(title, filled = choices.size == 1) { reply(index) }
        }
        // With one answer the user does the step, and it would be in the way.
        if (choices.size == 1) mascot.visibility = View.INVISIBLE
        if (about == null) return
        mark(about, 4000)
        // Only after this layout is the size of the question known.
        bar.addOnLayoutChangeListener(object : View.OnLayoutChangeListener {
            override fun onLayoutChange(
                view: View,
                left: Int, top: Int, right: Int, bottom: Int,
                oldLeft: Int, oldTop: Int, oldRight: Int, oldBottom: Int,
            ) {
                view.removeOnLayoutChangeListener(this)
                view.post { makeRoomFor(about) }
            }
        })
    }

    fun askInWords(text: String) {
        question(text)
        addAnswer(label("answer", "Answer"), filled = true) { openInput() }
    }

    private fun reply(index: Int) {
        // A tap this soon was meant for what was here before the question.
        if (SystemClock.uptimeMillis() - askedAt < 700) return
        val waiting = answer ?: return
        answer = null
        idle()
        waiting(index)
    }

    private fun openInput() {
        // The keyboard needs the user's touches, so Blorple waits.
        if (sign.state == State.WORKING) {
            typing = true
            setPaused(true)
        }
        input.visibility = View.VISIBLE
        buttons(View.GONE)
        focusable(true)
        input.requestFocus()
        answers.removeAllViews()
        val row = LinearLayout(context)
        row.addView(
            button(label("cancel", "Cancel"), false) {
                closeInput()
                if (typing) setPaused(false)
            },
            LinearLayout.LayoutParams(0, -2, 1f).apply { marginEnd = dp(8) },
        )
        row.addView(
            button(label("send", "Send"), true) { submit() },
            LinearLayout.LayoutParams(0, -2, 1f),
        )
        answers.addView(row, LinearLayout.LayoutParams(-1, -2))
        input.post {
            context.getSystemService(InputMethodManager::class.java)
                .showSoftInput(input, InputMethodManager.SHOW_IMPLICIT)
        }
    }

    private fun submit() {
        val said = input.text.toString().trim()
        closeInput()
        if (said.isNotEmpty()) say(said)
    }

    private fun closeInput() {
        if (input.visibility == View.GONE) return
        context.getSystemService(InputMethodManager::class.java)
            .hideSoftInputFromWindow(input.windowToken, 0)
        input.text.clear()
        input.visibility = View.GONE
        focusable(false)
        answers.removeAllViews()
        if (sign.state == State.ASKING) {
            stop.visibility = View.VISIBLE
            addAnswer(label("answer", "Answer"), filled = true) { openInput() }
        } else {
            buttons(View.VISIBLE)
        }
    }

    private fun focusable(on: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        params.flags = if (on) params.flags and flag.inv() else params.flags or flag
        if (shown) windows.updateViewLayout(bar, params)
    }

    fun covers(area: Rect): Boolean {
        if (!shown) return false
        val at = IntArray(2)
        bar.getLocationOnScreen(at)
        return Rect.intersects(area, Rect(at[0], at[1], at[0] + bar.width, at[1] + bar.height))
    }

    /** Moves the bar to the other end of the screen when it covers [area]. */
    fun makeRoomFor(area: Rect) {
        if (!covers(area)) return
        atTop = !atTop
        place()
    }

    /** Keeps the bar off the keyboard, which starts at [keyboard] when it is open. */
    fun stayAbove(keyboard: Int?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val height = keyboard?.let { windows.maximumWindowMetrics.bounds.height() - it } ?: 0
        if (height == keyboardHeight) return
        keyboardHeight = height
        if (shown && !atTop) place()
    }

    private fun place() {
        params.gravity = if (atTop) Gravity.TOP else Gravity.BOTTOM
        params.y = if (atTop) dp(40) else maxOf(dp(40), keyboardHeight + dp(8))
        windows.updateViewLayout(bar, params)
    }

    private fun outlineView(): View {
        // White inside black shows on a light, a dark and a busy screen.
        val black = GradientDrawable().apply {
            setStroke(dp(7), Color.BLACK)
            cornerRadius = dp(16).toFloat()
        }
        val white = GradientDrawable().apply {
            setStroke(dp(3), Color.WHITE)
            cornerRadius = dp(14).toFloat()
        }
        return View(context).apply {
            background = LayerDrawable(
                arrayOf(black, InsetDrawable(white, dp(2))),
            )
            visibility = View.GONE
        }
    }

    /** Outlines the control that is used next for [millis] and points at it. */
    fun mark(control: Rect, millis: Long) {
        if (!shown) return
        val pad = dp(6)
        outlineParams.width = control.width() + pad * 2
        outlineParams.height = control.height() + pad * 2
        outlineParams.x = control.left - pad
        outlineParams.y = control.top - pad
        outline.visibility = View.VISIBLE
        windows.updateViewLayout(outline, outlineParams)
        outline.removeCallbacks(hideOutline)
        outline.postDelayed(hideOutline, millis)
        mascot.moveTo(control.exactCenterX(), control.exactCenterY())
    }

    /**
     * Leaves the result on screen until the user closes it, or only for a
     * moment when it is a [brief] answer or the user stopped the task.
     */
    fun finish(text: String, ok: Boolean, brief: Boolean = false) {
        val leaves = brief || !stop.isEnabled
        stop.isEnabled = true
        answer?.invoke(-1)
        answer = null
        question(text)
        state(if (ok) State.DONE else State.FAILED)
        glow.remove()
        mascot.leave(ok)
        if (!leaves) {
            stop.visibility = View.GONE
            addAnswer(label("close", "Close"), filled = true) { remove() }
        }
        // Android's "Time to take action" setting can make this longer.
        val wait = context.getSystemService(AccessibilityManager::class.java)
            .getRecommendedTimeoutMillis(
                if (leaves) 5_000 else 20_000,
                AccessibilityManager.FLAG_CONTENT_TEXT or AccessibilityManager.FLAG_CONTENT_CONTROLS,
            )
        bar.postDelayed({ remove() }, wait.toLong())
    }

    fun remove() {
        answer?.invoke(-1)
        answer = null
        mascot.remove()
        glow.remove()
        if (!shown) return
        shown = false
        outline.removeCallbacks(hideOutline)
        windows.removeView(outline)
        windows.removeView(bar)
    }
}
