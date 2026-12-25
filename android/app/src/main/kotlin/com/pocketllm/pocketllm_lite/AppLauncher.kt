package com.pocketllm.pocketllm_lite

import android.app.SearchManager
import android.content.Context
import android.content.Intent
import android.provider.MediaStore

/** Opens other apps the way any launcher does, with a search if they take one. */
object AppLauncher {
    /** Every app with an icon in the launcher. The list stays on the phone. */
    fun apps(context: Context): List<Map<String, String>> =
        context.packageManager.queryIntentActivities(
            Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER),
            0,
        ).map {
            mapOf(
                "label" to it.loadLabel(context.packageManager).toString(),
                "package" to it.activityInfo.packageName,
            )
        }.distinctBy { it["package"] }

    /**
     * Opens [pkg]. With a [search], the app is asked to play it ([play]) or to
     * search for it. Returns what happened: `playing`, `searched`, `opened`
     * (the app takes no such request) or `none`.
     */
    fun open(context: Context, pkg: String, search: String, play: Boolean): String {
        if (search.isNotBlank()) {
            if (play && start(context, request(MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH, pkg, search))) {
                return "playing"
            }
            if (start(context, request(Intent.ACTION_SEARCH, pkg, search))) return "searched"
        }
        val launch = context.packageManager.getLaunchIntentForPackage(pkg) ?: return "none"
        return if (start(context, launch.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP))) "opened" else "none"
    }

    private fun request(action: String, pkg: String, search: String) = Intent(action)
        .setPackage(pkg)
        .putExtra(SearchManager.QUERY, search)
        .apply {
            if (action == MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH) {
                putExtra(MediaStore.EXTRA_MEDIA_FOCUS, "vnd.android.cursor.item/*")
            }
        }

    private fun start(context: Context, intent: Intent): Boolean = try {
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (_: android.content.ActivityNotFoundException) {
        false
    } catch (_: SecurityException) {
        // The app keeps that screen to itself.
        false
    }
}
