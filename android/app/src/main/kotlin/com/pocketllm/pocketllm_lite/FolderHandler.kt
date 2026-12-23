package com.pocketllm.pocketllm_lite

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.FileNotFoundException
import java.util.concurrent.Executors

/**
 * Reads and writes text files in folders the user picked with Android's own
 * folder picker (an Obsidian vault, Documents, an SD card folder). Android
 * keeps the grant, so the list of folders is never stored by the app, and
 * nothing outside a picked folder can be reached.
 *
 * Paths look like "Vault/Projects/plan.md": the folder's name, then the way
 * down. Every step is matched against real children, so ".." leads nowhere.
 */
class FolderHandler(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val resolver get() = activity.contentResolver
    private var pendingPick: MethodChannel.Result? = null

    private class Root(val tree: Uri, val name: String, val available: Boolean)

    private class Doc(
        val uri: Uri,
        val id: String,
        val name: String,
        val mime: String,
        val size: Long,
        val modified: Long,
    ) {
        val isFolder get() = mime == Document.MIME_TYPE_DIR
    }

    private class FolderException(message: String) : Exception(message)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "list" -> run(result) {
                roots().map {
                    mapOf("name" to it.name, "uri" to it.tree.toString(), "available" to it.available)
                }
            }
            "pick" -> pick(result)
            "remove" -> run(result) {
                val uri = Uri.parse(call.argument<String>("uri").orEmpty())
                val held = resolver.persistedUriPermissions.find { it.uri == uri }
                if (held != null) {
                    var flags = 0
                    if (held.isReadPermission) flags = flags or Intent.FLAG_GRANT_READ_URI_PERMISSION
                    if (held.isWritePermission) flags = flags or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    resolver.releasePersistableUriPermission(uri, flags)
                }
                true
            }
            "search" -> run(result) {
                search(call.argument<String>("query").orEmpty(), call.argument<Int>("limit") ?: 10)
            }
            "read" -> run(result) { read(call.argument<String>("path").orEmpty()) }
            "write" -> run(result) {
                write(
                    call.argument<String>("path").orEmpty(),
                    call.argument<String>("content").orEmpty(),
                    call.argument<String>("mode") ?: "create",
                )
            }
            else -> result.notImplemented()
        }
    }

    private fun pick(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("BUSY", "The folder picker is already open.", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
        )
        pendingPick = result
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQUEST_CODE_FOLDER)
        } catch (_: ActivityNotFoundException) {
            pendingPick = null
            result.error("FOLDER", "This phone has no folder picker.", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE_FOLDER) return false
        // Null when Android closed the app behind the picker. The grant is
        // still kept, so the folder is there when the app asks for the list.
        val result = pendingPick
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result?.success(false)
            return true
        }
        try {
            val access = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            resolver.takePersistableUriPermission(uri, data.flags and access)
            result?.success(true)
        } catch (e: SecurityException) {
            result?.error("FOLDER", "Android did not give access to this folder.", null)
        }
        return true
    }

    fun dispose() = executor.shutdown()

    private fun run(result: MethodChannel.Result, action: () -> Any?) {
        executor.execute {
            try {
                val value = action()
                mainHandler.post { result.success(value) }
            } catch (e: FolderException) {
                mainHandler.post { result.error("FOLDER", e.message, null) }
            } catch (_: SecurityException) {
                mainHandler.post {
                    result.error("FOLDER", "Android no longer allows access to this folder. Add it again.", null)
                }
            } catch (_: FileNotFoundException) {
                mainHandler.post { result.error("FOLDER", "The file is no longer there.", null) }
            } catch (e: Exception) {
                mainHandler.post { result.error("FOLDER", "The folder could not be used: ${e.message}", null) }
            }
        }
    }

    private fun roots(): List<Root> {
        val taken = mutableSetOf<String>()
        return resolver.persistedUriPermissions
            .filter { it.isReadPermission && DocumentsContract.isTreeUri(it.uri) }
            .sortedBy { it.persistedTime }
            .map { held ->
                val id = DocumentsContract.getTreeDocumentId(held.uri)
                val doc = try {
                    query(DocumentsContract.buildDocumentUriUsingTree(held.uri, id), held.uri).firstOrNull()
                } catch (_: Exception) {
                    null
                }
                val base = doc?.name ?: id.substringAfterLast('/').substringAfterLast(':').ifEmpty { "Folder" }
                var name = base
                var n = 2
                while (!taken.add(name)) name = "$base (${n++})"
                Root(held.uri, name, doc != null)
            }
    }

    private fun query(uri: Uri, tree: Uri): List<Doc> {
        val out = mutableListOf<Doc>()
        resolver.query(uri, COLUMNS, null, null, null)?.use { c ->
            while (c.moveToNext()) {
                val id = c.getString(0) ?: continue
                out += Doc(
                    uri = DocumentsContract.buildDocumentUriUsingTree(tree, id),
                    id = id,
                    name = c.getString(1) ?: continue,
                    mime = c.getString(2).orEmpty(),
                    size = if (c.isNull(3)) -1 else c.getLong(3),
                    modified = if (c.isNull(4)) 0 else c.getLong(4),
                )
            }
        }
        return out
    }

    /** Children the assistant may see. Hidden ones (".obsidian") hold app settings and code. */
    private fun children(tree: Uri, parentId: String): List<Doc> =
        query(DocumentsContract.buildChildDocumentsUriUsingTree(tree, parentId), tree)
            .filter { !it.name.startsWith(".") }

    private fun search(text: String, limit: Int): Map<String, Any?> {
        val roots = roots()
        if (roots.isEmpty()) throw FolderException(NO_FOLDER)
        val words = text.lowercase().split(Regex("[^\\p{L}\\p{N}]+")).filter { it.isNotEmpty() }
        val deadline = SystemClock.elapsedRealtime() + SEARCH_MS
        var complete = roots.all { it.available }
        val files = mutableListOf<Pair<String, Doc>>()

        val queue = ArrayDeque<Triple<Uri, String, String>>()
        for (root in roots.filter { it.available }) {
            queue += Triple(root.tree, DocumentsContract.getTreeDocumentId(root.tree), root.name)
        }
        while (queue.isNotEmpty()) {
            if (files.size >= MAX_FILES || SystemClock.elapsedRealtime() > deadline) {
                complete = false
                break
            }
            val (tree, id, path) = queue.removeFirst()
            for (doc in children(tree, id)) {
                val at = "$path/${doc.name}"
                if (doc.isFolder) queue += Triple(tree, doc.id, at) else files += at to doc
            }
        }
        files.sortByDescending { it.second.modified }

        fun row(path: String, doc: Doc, excerpt: String?): Map<String, Any?> = mapOf(
            "path" to path,
            "modified" to doc.modified,
            "size" to doc.size,
            "excerpt" to excerpt,
        )
        if (words.isEmpty()) {
            return mapOf(
                "files" to files.take(limit).map { row(it.first, it.second, null) },
                "total" to files.size,
                "complete" to complete,
            )
        }

        val named = files.filter { (path, _) -> path.lowercase().let { p -> words.all(p::contains) } }
        val hits = named.map { row(it.first, it.second, null) }.take(limit).toMutableList()
        val seen = named.mapTo(mutableSetOf()) { it.first }
        // Files with only some of the words. A model often adds a word that is
        // not in the note ("starter name"), so these are used when no file has
        // them all.
        val partial = mutableListOf<Pair<Int, Map<String, Any?>>>()
        for ((path, doc) in files) {
            if (hits.size >= limit) break
            if (path in seen || !isText(doc) || doc.size > MAX_BYTES) continue
            if (SystemClock.elapsedRealtime() > deadline) {
                complete = false
                break
            }
            val body = try {
                text(doc)
            } catch (_: Exception) {
                continue
            }
            val lower = body.lowercase()
            val found = words.filter(lower::contains)
            if (found.size * 2 < words.size || found.isEmpty()) continue
            val at = lower.indexOf(found.first()).coerceAtMost(body.length)
            val hit = row(
                path,
                doc,
                body.substring((at - 80).coerceAtLeast(0), (at + 160).coerceAtMost(body.length))
                    .replace(Regex("\\s+"), " ").trim(),
            )
            if (found.size == words.size) hits.add(hit) else partial.add(found.size to hit)
        }
        if (hits.isEmpty()) {
            hits.addAll(partial.sortedByDescending { it.first }.take(limit).map { it.second })
        }
        return mapOf("files" to hits, "complete" to complete)
    }

    private fun isText(doc: Doc) =
        doc.mime.startsWith("text/") || doc.name.substringAfterLast('.', "").lowercase() in TEXT_TYPES

    private fun text(doc: Doc): String {
        val bytes = resolver.openInputStream(doc.uri)?.use { input ->
            val out = java.io.ByteArrayOutputStream()
            val buffer = ByteArray(16 * 1024)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                out.write(buffer, 0, n)
                if (out.size() > MAX_BYTES) throw FolderException("${doc.name} is too large to read here.")
            }
            out.toByteArray()
        } ?: throw FileNotFoundException()
        return String(bytes, Charsets.UTF_8).removePrefix("\uFEFF")
    }

    private fun steps(path: String): List<String> {
        val steps = path.trim().trim('/').split('/').filter { it.isNotEmpty() }
        if (steps.any { it.startsWith(".") }) throw FolderException("Hidden files are off limits.")
        if (steps.size < 2) throw FolderException("Give the full path, for example \"Folder/note.md\".")
        return steps
    }

    private fun rootOf(steps: List<String>): Root {
        val roots = roots()
        if (roots.isEmpty()) throw FolderException(NO_FOLDER)
        return roots.find { it.name == steps.first() }
            ?: throw FolderException(
                "No connected folder is called \"${steps.first()}\". Connected: ${roots.joinToString { it.name }}.",
            )
    }

    /** Exact name first; storage on phones ignores case, so models may too. */
    private fun child(tree: Uri, parentId: String, name: String): Doc? {
        val all = children(tree, parentId)
        return all.find { it.name == name } ?: all.find { it.name.equals(name, ignoreCase = true) }
    }

    private fun read(path: String): Map<String, Any?> {
        val steps = steps(path)
        val root = rootOf(steps)
        var id = DocumentsContract.getTreeDocumentId(root.tree)
        var doc: Doc? = null
        for (step in steps.drop(1)) {
            doc = child(root.tree, id, step) ?: throw FolderException("$path does not exist.")
            id = doc.id
        }
        if (doc!!.isFolder) throw FolderException("$path is a folder.")
        if (!isText(doc)) throw FolderException("${doc.name} is not a text file.")
        return mapOf("text" to text(doc), "modified" to doc.modified)
    }

    private fun write(path: String, content: String, mode: String): Map<String, Any?> {
        val steps = steps(path)
        val root = rootOf(steps)
        val name = steps.last()
        if (name.substringAfterLast('.', "").lowercase() !in TEXT_TYPES) {
            throw FolderException("Only text files can be written, for example .md or .txt.")
        }
        var parentId = DocumentsContract.getTreeDocumentId(root.tree)
        for (step in steps.subList(1, steps.size - 1)) {
            val next = child(root.tree, parentId, step)
            parentId = when {
                next == null -> DocumentsContract.getDocumentId(
                    create(root.tree, parentId, Document.MIME_TYPE_DIR, step),
                )
                next.isFolder -> next.id
                else -> throw FolderException("$step is a file, not a folder.")
            }
        }
        val existing = child(root.tree, parentId, name)
        if (existing == null) {
            // A plain type, so the provider does not add an extension of its own.
            val uri = create(root.tree, parentId, "application/octet-stream", name)
            put(uri, content)
            return mapOf("created" to true)
        }
        if (existing.isFolder) throw FolderException("$path is a folder.")
        if (mode == "create") {
            throw FolderException("$path already exists. Use append to add to it or replace to rewrite it.")
        }
        val before = text(existing)
        val after = if (mode == "append") {
            before + (if (before.isEmpty() || before.endsWith("\n")) "" else "\n") + content
        } else {
            content
        }
        try {
            put(existing.uri, after)
        } catch (e: Exception) {
            // Opening the file empties it, so a failed write must not cost the old text.
            try {
                put(existing.uri, before)
            } catch (_: Exception) {
            }
            throw e
        }
        return mapOf("created" to false)
    }

    private fun create(tree: Uri, parentId: String, mime: String, name: String): Uri =
        DocumentsContract.createDocument(
            resolver,
            DocumentsContract.buildDocumentUriUsingTree(tree, parentId),
            mime,
            name,
        ) ?: throw FolderException("$name could not be created.")

    private fun put(uri: Uri, content: String) {
        val stream = resolver.openOutputStream(uri, "wt") ?: throw FileNotFoundException()
        stream.use { it.write(content.toByteArray(Charsets.UTF_8)) }
    }

    companion object {
        const val REQUEST_CODE_FOLDER = 7410
        private const val MAX_BYTES = 1024 * 1024
        private const val MAX_FILES = 5000
        private const val SEARCH_MS = 12_000L
        private const val NO_FOLDER =
            "No folder is connected on this phone. The user can add one under Connectors."
        private val COLUMNS = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
        private val TEXT_TYPES = setOf(
            "md", "markdown", "txt", "text", "csv", "tsv", "json", "yaml", "yml", "toml", "xml", "html", "htm",
            "css", "js", "ts", "tsx", "jsx", "py", "dart", "kt", "java", "go", "rs", "c", "h", "cpp", "sh", "sql",
            "log", "ini", "conf", "org", "rst", "tex", "srt", "ics", "vcf", "canvas",
        )
    }
}
