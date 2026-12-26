package app.blorple.shared

import android.app.SearchManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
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

    private val KINDS = mapOf(
        "maps" to Intent.CATEGORY_APP_MAPS,
        "music" to Intent.CATEGORY_APP_MUSIC,
        "messages" to Intent.CATEGORY_APP_MESSAGING,
        "email" to Intent.CATEGORY_APP_EMAIL,
        "calendar" to Intent.CATEGORY_APP_CALENDAR,
        "contacts" to Intent.CATEGORY_APP_CONTACTS,
        "photos" to Intent.CATEGORY_APP_GALLERY,
        "calculator" to Intent.CATEGORY_APP_CALCULATOR,
    )

    /** The app the user has for a [kind] of thing, such as `browser`. */
    fun usual(context: Context, kind: String): String? {
        val request = if (kind == "browser") {
            Intent(Intent.ACTION_VIEW, Uri.parse("https:")).addCategory(Intent.CATEGORY_BROWSABLE)
        } else {
            Intent(Intent.ACTION_MAIN).addCategory(KINDS[kind] ?: return null)
        }
        val packages = context.packageManager
        val default = PackageManager.MATCH_DEFAULT_ONLY
        // "android" is the question which app to use. Then the first will do.
        return packages.resolveActivity(request, default)?.activityInfo?.packageName
            ?.takeIf { it != "android" }
            ?: packages.queryIntentActivities(request, default).firstOrNull()?.activityInfo?.packageName
    }

    /**
     * Opens [pkg], on the results for [search] when the app takes searches from
     * others. Returns `searched`, `opened` or `none`.
     */
    fun open(context: Context, pkg: String, search: String): String {
        if (search.isNotBlank()) {
            // Map apps take a place, the Google app a web search and YouTube a
            // search. Some music apps take only the fourth, which shows results
            // more often than it plays. A browser takes a page of results, from
            // a site that does not ask about cookies first.
            val requests = listOf(
                Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode(search))),
                Intent(Intent.ACTION_WEB_SEARCH).putExtra(SearchManager.QUERY, search),
                Intent(Intent.ACTION_SEARCH).putExtra(SearchManager.QUERY, search),
                Intent(MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH).putExtra(SearchManager.QUERY, search),
                Intent(Intent.ACTION_VIEW, Uri.parse("https://duckduckgo.com/?q=" + Uri.encode(search)))
                    .addCategory(Intent.CATEGORY_BROWSABLE),
            )
            if (requests.any { start(context, it.setPackage(pkg)) }) return "searched"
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
