package app.blorple.control

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PixelFormat
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.LinearInterpolator
import android.view.animation.PathInterpolator
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.sin

/**
 * Blorple's pointer. It floats and blinks while a task runs, glides to the
 * control that is used next, and pops when it taps.
 *
 * It only shows what happens: touches pass through it, screen readers skip it,
 * and it moves without animation when Android's animations are off.
 */
@SuppressLint("ViewConstructor")
class Mascot(context: Context, private val windows: WindowManager) : View(context) {
    private val dp = resources.displayMetrics.density
    private val body = checkNotNull(context.getDrawable(R.drawable.mascot))
    private val shape = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        strokeCap = Paint.Cap.ROUND
    }

    /** Where the tip points on the screen. */
    private var tipX = 0f
    private var tipY = 0f

    private var loop = 0f
    private var scale = 1f
    private var lift = 0f
    private var tilt = 0f

    /** From 0 to 1 while the rings of a tap spread. */
    private var pop = 1f
    private var happy = false

    /** How loud the user speaks to it, from 0 to 1. */
    var loud = 0f
    private var ear = 0f
    private var shown = false
    private var drawnAt = 0L
    private var glide: Animator? = null
    private var play: Animator? = null

    private val idle = ValueAnimator.ofFloat(0f, 1f).apply {
        duration = 2600
        repeatCount = ValueAnimator.INFINITE
        interpolator = LinearInterpolator()
        addUpdateListener {
            loop = it.animatedValue as Float
            // 30 frames a second are enough here and leave the phone to the model.
            if (drawingTime - drawnAt >= 32) invalidate()
        }
    }

    private val params = WindowManager.LayoutParams(
        (SIZE * dp).toInt(),
        (SIZE * dp).toInt(),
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
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    fun show() {
        val screen = resources.displayMetrics
        tipX = screen.widthPixels * .5f
        tipY = screen.heightPixels * .45f
        place()
        windows.addView(this, params)
        shown = true
        if (!ValueAnimator.areAnimatorsEnabled()) return
        idle.start()
        run(420) { scale = it + sin(it * PI.toFloat()) * .25f }
    }

    fun remove() {
        if (!shown) return
        shown = false
        idle.cancel()
        glide?.cancel()
        play?.cancel()
        windows.removeViewImmediate(this)
    }

    /** Glides to a point, leaning into the turn like something with weight. */
    fun moveTo(x: Float, y: Float, millis: Long = GLIDE_MILLIS) {
        if (!shown) return
        glide?.cancel()
        val fromX = tipX
        val fromY = tipY
        if (!ValueAnimator.areAnimatorsEnabled()) {
            tipX = x
            tipY = y
            return place()
        }
        val lean = ((x - fromX) / resources.displayMetrics.widthPixels * 40f).coerceIn(-18f, 18f)
        glide = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = millis
            interpolator = PathInterpolator(.35f, 0f, .15f, 1f)
            addUpdateListener {
                val t = it.animatedValue as Float
                tipX = fromX + (x - fromX) * t
                tipY = fromY + (y - fromY) * t
                tilt = lean * sin(t * PI.toFloat())
                place()
                invalidate()
            }
            start()
        }
    }

    /** Presses down, sends rings out from the tip and springs back. */
    fun tap(long: Boolean = false) = run(if (long) 900 else 620, happy = true) {
        pop = it
        scale = if (it < .16f) {
            1f - .3f * (it / .16f)
        } else {
            val u = (it - .16f) / .84f
            1f - .3f * exp(-3.4f * u) * cos(u * 3f * PI.toFloat())
        }
    }

    /** Drags its finger over the screen when a list is scrolled. */
    fun swipe(fromX: Float, fromY: Float, toX: Float, toY: Float) {
        moveTo(fromX, fromY, 180)
        postDelayed({ moveTo(toX, toY, 320) }, 190)
    }

    /** A hop when the task worked, then it leaves. */
    fun leave(ok: Boolean) {
        if (!shown || !ValueAnimator.areAnimatorsEnabled()) return remove()
        val hop = if (ok) .7f else 0f
        run(if (ok) 1100 else 300, happy = ok, then = ::remove) {
            if (it < hop) {
                val t = it / hop
                lift = sin((t * 2f % 1f) * PI.toFloat()) * (if (t < .5f) 26f else 12f)
            } else {
                lift = 0f
                scale = 1f - (it - hop) / (1f - hop)
            }
        }
    }

    private fun run(
        millis: Long,
        happy: Boolean = false,
        then: () -> Unit = {},
        frame: (Float) -> Unit,
    ) {
        if (!shown) return
        play?.cancel()
        if (!ValueAnimator.areAnimatorsEnabled()) return
        this.happy = happy
        play = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = millis
            interpolator = LinearInterpolator()
            addUpdateListener {
                frame(it.animatedValue as Float)
                invalidate()
            }
            addListener(object : AnimatorListenerAdapter() {
                private var cancelled = false

                override fun onAnimationCancel(animation: Animator) {
                    cancelled = true
                }

                override fun onAnimationEnd(animation: Animator) {
                    scale = 1f
                    lift = 0f
                    pop = 1f
                    this@Mascot.happy = false
                    if (cancelled) return
                    then()
                }
            })
            start()
        }
    }

    private fun place() {
        params.x = (tipX - TIP * dp).toInt()
        params.y = (tipY - TIP * dp).toInt()
        if (shown) windows.updateViewLayout(this, params)
    }

    override fun onDraw(canvas: Canvas) {
        drawnAt = drawingTime
        canvas.scale(dp, dp)
        canvas.translate(TIP, TIP)
        if (pop < 1f) drawPop(canvas)
        val float = sin(loop * 2f * PI.toFloat())
        canvas.translate(0f, float * 1.6f - lift)
        canvas.rotate(tilt + float * 1.5f)
        ear += (loud - ear) * .35f
        canvas.scale(scale + ear * .3f, scale + ear * .3f)
        // From here the units are those of the picture.
        canvas.translate(-TIP_X, -TIP_Y)
        drawWaves(canvas)
        body.setBounds(0, 0, BODY_WIDTH, BODY_HEIGHT)
        body.draw(canvas)
        drawEye(canvas, 21.6f)
        drawEye(canvas, 31.6f)
    }

    private fun drawWaves(canvas: Canvas) {
        for (ring in 0..1) {
            val radius = 14.8f + ring * 8.7f
            val glow = .55f + .45f * sin((loop * 2f - ring * .25f) * 2f * PI.toFloat())
            shape.style = Paint.Style.STROKE
            for ((width, color) in listOf(5.6f to Color.WHITE, 3.4f to VIOLET)) {
                shape.strokeWidth = width
                shape.color = color
                shape.alpha = (255 * glow).toInt()
                canvas.drawArc(
                    11.2f - radius, 11.2f - radius, 11.2f + radius, 11.2f + radius,
                    172f, 106f, false, shape,
                )
            }
        }
    }

    private fun drawEye(canvas: Canvas, x: Float) {
        shape.color = Color.WHITE
        if (happy) {
            shape.style = Paint.Style.STROKE
            shape.strokeWidth = 2.8f
            canvas.drawArc(x - 3.4f, 30f, x + 3.4f, 38f, 190f, 160f, false, shape)
            return
        }
        shape.style = Paint.Style.FILL
        val open = if (loop in .9f..<.95f) .8f else 5.2f
        canvas.drawRoundRect(x - 2.1f, 33f - open, x + 2.1f, 33f + open, 2.1f, 2.1f, shape)
    }

    private fun drawPop(canvas: Canvas) {
        val out = 1f - (1f - pop) * (1f - pop)
        shape.style = Paint.Style.STROKE
        for ((width, color) in listOf(6f to Color.WHITE, 3.4f to VIOLET)) {
            shape.color = color
            shape.alpha = (255 * (1f - pop)).toInt()
            shape.strokeWidth = width * (1f - pop * .6f)
            canvas.drawCircle(0f, 0f, 6f + 32f * out, shape)
            for (i in 0 until 8) {
                val angle = i * PI.toFloat() / 4f + .4f
                val near = 16f + 24f * out
                val far = near + 9f * (1f - pop)
                canvas.drawLine(
                    cos(angle) * near, sin(angle) * near,
                    cos(angle) * far, sin(angle) * far,
                    shape,
                )
            }
        }
    }

    companion object {
        const val GLIDE_MILLIS = 380L

        /** All in dp: the window, the tip in it, and the picture with its tip. */
        private const val SIZE = 156f
        private const val TIP = 62f
        private const val BODY_WIDTH = 65
        private const val BODY_HEIGHT = 80
        private const val TIP_X = 7.7f
        private const val TIP_Y = 6.5f
        private val VIOLET = Color.rgb(106, 59, 255)
    }
}
