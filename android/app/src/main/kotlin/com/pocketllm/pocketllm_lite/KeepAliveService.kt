package com.pocketllm.pocketllm_lite

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.annotation.RequiresApi
import androidx.core.app.NotificationCompat

/**
 * Keeps the app process alive while a model download or a long generation is
 * running, so Android does not kill it when the user switches to another app.
 *
 * It does no work itself. Dart keeps doing the download or inference; this
 * service only holds the foreground notification that makes the process a
 * high-priority one. The notification shows what is running and has a Stop
 * action only through the app, never a hidden one.
 */
class KeepAliveService : Service() {
    private val handler = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Blorple"
        val text = intent?.getStringExtra(EXTRA_TEXT) ?: "Working in the background"
        val progress = intent?.getIntExtra(EXTRA_PROGRESS, -1) ?: -1
        val kind = intent?.getStringExtra(EXTRA_KIND) ?: KIND_DOWNLOAD
        ensureChannel()
        val notification = buildNotification(title, text, progress)
        handler.removeCallbacksAndMessages(null)
        // A reply is short work with no data transfer, so on Android 14 and
        // newer it uses the short-service type (no extra permission). Downloads
        // use the data-sync type.
        val shortService = kind == KIND_REPLY && Build.VERSION.SDK_INT >= 34
        try {
            if (shortService) {
                startShort(notification)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: IllegalStateException) {
            // Refused in the background. The work goes on unprotected.
            stopSelf()
        }
        if (startsUnderway > 0) startsUnderway--
        if (startsUnderway == 0 && stopAfterStart) {
            stopAfterStart = false
            handler.removeCallbacksAndMessages(null)
            stopForegroundCompat()
            stopSelf()
        }
        // If the process is killed there is nothing to resume here. Dart
        // resumes downloads itself when the user retries.
        return START_NOT_STICKY
    }

    /**
     * A short service may run for three minutes, and a long reply on a slow
     * phone takes more. Starting it again gives it three more, which Android
     * allows only while the app is on screen.
     */
    @RequiresApi(34)
    private fun startShort(notification: Notification) {
        startForeground(
            NOTIFICATION_ID,
            notification,
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE,
        )
        handler.postDelayed({
            try {
                startShort(notification)
            } catch (e: IllegalStateException) {
                // In the background: onTimeout ends the service.
            }
        }, SHORT_SERVICE_RENEW_MS)
    }

    // The service has to stop within seconds of a timeout. If it does not,
    // Android reports the whole app as not responding (short service) or ends
    // it (data sync, from Android 15).
    override fun onTimeout(startId: Int) = endAfterTimeout()

    override fun onTimeout(startId: Int, fgsType: Int) = endAfterTimeout()

    private fun endAfterTimeout() {
        startsUnderway = 0
        handler.removeCallbacksAndMessages(null)
        stopForegroundCompat()
        stopSelf()
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    private fun buildNotification(title: String, text: String, progress: Int): Notification {
        val openApp = packageManager.getLaunchIntentForPackage(packageName)
        val pending = PendingIntent.getActivity(
            this,
            0,
            openApp,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(pending)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
        if (progress in 0..100) {
            builder.setProgress(100, progress, false)
        } else {
            builder.setProgress(0, 0, true)
        }
        return builder.build()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Downloads and long tasks",
            NotificationManager.IMPORTANCE_LOW,
        )
        channel.description = "Shown while a model downloads or a long reply is generated."
        manager.createNotificationChannel(channel)
    }

    @Suppress("DEPRECATION")
    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            stopForeground(true)
        }
    }

    companion object {
        const val ACTION_STOP = "com.pocketllm.pocketllm_lite.KEEP_ALIVE_STOP"
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"
        const val EXTRA_PROGRESS = "progress"
        const val EXTRA_KIND = "kind"
        const val KIND_DOWNLOAD = "download"
        const val KIND_REPLY = "reply"
        private const val CHANNEL_ID = "pocketllm_keep_alive"
        private const val NOTIFICATION_ID = 4101
        private const val SHORT_SERVICE_RENEW_MS = 150_000L

        // Android crashes the app when a service is stopped between
        // startForegroundService and startForeground. A reply that fails at
        // once would do that, so its stop waits for the start to arrive. Only
        // the main thread uses these.
        private var startsUnderway = 0
        private var stopAfterStart = false

        fun start(context: Context, title: String, text: String, progress: Int, kind: String) {
            val intent = Intent(context, KeepAliveService::class.java)
                .putExtra(EXTRA_KIND, kind)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_TEXT, text)
                .putExtra(EXTRA_PROGRESS, progress)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
                startsUnderway++
                stopAfterStart = false
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            if (startsUnderway > 0) {
                stopAfterStart = true
                return
            }
            context.stopService(Intent(context, KeepAliveService::class.java))
        }
    }
}
