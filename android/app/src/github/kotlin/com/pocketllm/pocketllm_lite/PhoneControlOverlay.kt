package com.pocketllm.pocketllm_lite

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
import android.text.InputFilter
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * The bar shown over other apps while a task runs: what is happening, Stop,
 * a way to add an instruction, and the questions only the user may answer.
 */
@SuppressLint("ViewConstructor")
class PhoneControlOverlay(
    private val context: Context,
    private val labels: Map<String, String>,
    private val onStop: () -> Unit,
    private val onSaid: (String) -> Unit,
    private val onOutsideTouch: () -> Unit,
) {
    private val windows = context.getSystemService(WindowManager::class.java)
    private val density = context.resources.displayMetrics.density
    private val message = text(15f)
    private val buttons = LinearLayout(context).apply { gravity = Gravity.END }
    private val input = EditText(context)
    private val bar = Bar(context)
    private var ring: View? = null
    private var answer: ((Int) -> Unit)? = null
    private var atTop = true
    private var shown = false

    private fun dp(value: Int) = (value * density).toInt()

    private fun label(key: String, fallback: String) = labels[key] ?: fallback

    private inner class Bar(context: Context) : LinearLayout(context) {
        override fun dispatchTouchEvent(event: MotionEvent): Boolean {
            if (event.action == MotionEvent.ACTION_OUTSIDE) {
                onOutsideTouch()
                return true
            }
            // Refuse touches that passed through another app's window.
            if (event.flags and MotionEvent.FLAG_WINDOW_IS_OBSCURED != 0) return true
            return super.dispatchTouchEvent(event)
        }
    }

    private val params = WindowManager.LayoutParams(
        WindowManager.LayoutParams.MATCH_PARENT,
        WindowManager.LayoutParams.WRAP_CONTENT,
        WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
            WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
            WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
        PixelFormat.TRANSLUCENT,
    ).apply {
        gravity = Gravity.TOP
        y = dp(40)
        title = "Blorple"
    }

    init {
        bar.orientation = LinearLayout.VERTICAL
        bar.setPadding(dp(18), dp(12), dp(10), dp(8))
        bar.background = GradientDrawable().apply {
            setColor(Color.rgb(24, 24, 27))
            cornerRadius = dp(24).toFloat()
        }
        message.maxLines = 8
        message.accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        input.apply {
            setTextColor(Color.WHITE)
            setHintTextColor(Color.LTGRAY)
            hint = label("tellHint", "New instruction")
            filters = arrayOf(InputFilter.LengthFilter(500))
            imeOptions = EditorInfo.IME_ACTION_SEND
            setSingleLine()
            minHeight = dp(48)
            visibility = View.GONE
            setOnEditorActionListener { _, action, _ ->
                if (action == EditorInfo.IME_ACTION_SEND) submit()
                true
            }
        }
        val scroller = ScrollView(context).apply { addView(message) }
        bar.addView(scroller, LinearLayout.LayoutParams(-1, -2))
        bar.addView(input, LinearLayout.LayoutParams(-1, -2))
        bar.addView(buttons, LinearLayout.LayoutParams(-1, -2))
    }

    private fun text(size: Float) = TextView(context).apply {
        setTextColor(Color.WHITE)
        textSize = size
    }

    private fun button(title: String, filled: Boolean, onTap: () -> Unit) = text(14f).apply {
        text = title
        gravity = Gravity.CENTER
        minHeight = dp(48)
        minWidth = dp(64)
        setPadding(dp(16), 0, dp(16), 0)
        if (filled) {
            setTextColor(Color.BLACK)
            background = GradientDrawable().apply {
                setColor(Color.WHITE)
                cornerRadius = dp(24).toFloat()
            }
        }
        isClickable = true
        isFocusable = true
        accessibilityDelegate = object : View.AccessibilityDelegate() {
            override fun onInitializeAccessibilityNodeInfo(
                host: View,
                info: android.view.accessibility.AccessibilityNodeInfo,
            ) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.className = "android.widget.Button"
            }
        }
        setOnClickListener { onTap() }
    }

    fun show() {
        idleButtons()
        message.text = label("starting", "Starting")
        val side = dp(10)
        params.width = context.resources.displayMetrics.widthPixels - side * 2
        windows.addView(bar, params)
        shown = true
    }

    private fun idleButtons() {
        buttons.removeAllViews()
        buttons.addView(button(label("tell", "Tell"), false) { openInput() })
        buttons.addView(button(label("stop", "Stop"), true) { onStop() })
    }

    fun status(text: String) {
        if (answer == null) message.text = text
    }

    fun ask(text: String, answers: List<String>, onAnswer: (Int) -> Unit) {
        closeInput()
        answer?.invoke(-1)
        answer = onAnswer
        message.text = text
        buttons.removeAllViews()
        answers.forEachIndexed { index, title ->
            buttons.addView(button(title, false) { reply(index) })
        }
        buttons.addView(button(label("stop", "Stop"), true) { onStop() })
        bar.sendAccessibilityEvent(AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED)
    }

    private fun reply(index: Int) {
        val waiting = answer ?: return
        answer = null
        idleButtons()
        waiting(index)
    }

    private fun openInput() {
        input.visibility = View.VISIBLE
        focusable(true)
        input.requestFocus()
        buttons.removeAllViews()
        buttons.addView(button(label("cancel", "Cancel"), false) { closeInput() })
        buttons.addView(button(label("send", "Send"), true) { submit() })
        input.post {
            context.getSystemService(InputMethodManager::class.java)
                .showSoftInput(input, InputMethodManager.SHOW_IMPLICIT)
        }
    }

    private fun submit() {
        val said = input.text.toString().trim()
        closeInput()
        if (said.isNotEmpty()) onSaid(said)
    }

    private fun closeInput() {
        if (input.visibility == View.GONE) return
        context.getSystemService(InputMethodManager::class.java)
            .hideSoftInputFromWindow(input.windowToken, 0)
        input.text.clear()
        input.visibility = View.GONE
        focusable(false)
        idleButtons()
    }

    private fun focusable(on: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
        params.flags = if (on) params.flags and flag.inv() else params.flags or flag
        if (shown) windows.updateViewLayout(bar, params)
    }

    /** Puts the bar in the half of the screen that [y] is not in. */
    fun moveAwayFrom(y: Int) {
        val top = y > context.resources.displayMetrics.heightPixels / 2
        if (top == atTop || !shown) return
        atTop = top
        params.gravity = if (top) Gravity.TOP else Gravity.BOTTOM
        windows.updateViewLayout(bar, params)
    }

    fun covers(x: Int, y: Int): Boolean {
        if (!shown) return false
        val at = IntArray(2)
        bar.getLocationOnScreen(at)
        return Rect(at[0], at[1], at[0] + bar.width, at[1] + bar.height).contains(x, y)
    }

    /** Shows where the next touch goes. */
    fun mark(x: Int, y: Int) {
        clearMark()
        val size = dp(44)
        val view = View(context).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.argb(70, 24, 24, 27))
                setStroke(dp(3), Color.WHITE)
            }
        }
        windows.addView(
            view,
            WindowManager.LayoutParams(
                size,
                size,
                WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.START
                this.x = x - size / 2
                this.y = y - size / 2
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
            },
        )
        ring = view
        view.postDelayed({ if (ring === view) clearMark() }, 600)
    }

    private fun clearMark() {
        ring?.let { windows.removeView(it) }
        ring = null
    }

    /** Leaves the result on screen until the user closes it. */
    fun finish(text: String) {
        answer?.invoke(-1)
        answer = null
        closeInput()
        message.text = text
        buttons.removeAllViews()
        buttons.addView(button(label("close", "Close"), true) { remove() })
        bar.postDelayed({ remove() }, 20_000)
    }

    fun remove() {
        answer?.invoke(-1)
        answer = null
        clearMark()
        if (!shown) return
        shown = false
        windows.removeView(bar)
    }
}
