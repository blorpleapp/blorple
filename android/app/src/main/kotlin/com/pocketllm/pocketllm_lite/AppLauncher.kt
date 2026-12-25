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
     * Opens [pkg], on the results for [search] when the app takes searches from
     * others. Returns `searched`, `opened` or `none`.
     */
    fun open(context: Context, pkg: String, search: String): String {
        if (search.isNotBlank()) {
            // YouTube only answers the first. Some music apps only answer the
            // second, and most of them show results instead of playing.
            for (action in listOf(Intent.ACTION_SEARCH, MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH)) {
                val request = Intent(action).setPackage(pkg).putExtra(SearchManager.QUERY, search)
                if (start(context, request)) return "searched"
            }
        }
        val launch = context.packageManager.getLaunchIntentForPackage(pkg) ?: return "none"
        return if (start(context, launch.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP))) "opened" else "none"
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
