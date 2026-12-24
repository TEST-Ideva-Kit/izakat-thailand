package com.izakat.mobile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.DocumentsContract
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Temporary, user-selected image handles for the Golden Set evaluator.
 *
 * Nothing is persisted here. The Flutter layer copies a selected image into
 * its encrypted vault before asking [clear] to drop these handles.
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val channelName = "izakat/golden_import"
        private const val photoRequest = 7101
        private const val folderRequest = 7102
        private const val maxReadBytes = 15 * 1024 * 1024
        private val extensions = setOf("heic", "heif", "jpeg", "jpg", "png", "webp")
        private val mimeTypes = setOf("image/heic", "image/heif", "image/jpeg", "image/png", "image/webp")
    }

    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private var result: MethodChannel.Result? = null
    private var handles = emptyList<Uri>()
    private var folders = emptyList<Map<String, Any>>()
    private var selectedTree: Uri? = null
    private val savedTree: Uri?
        get() = contentResolver.persistedUriPermissions.firstOrNull {
            it.isReadPermission && DocumentsContract.isTreeUri(it.uri)
        }?.uri

    override fun onCreate(savedInstanceState: Bundle?) {
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler(::handle)
    }

    private fun handle(call: MethodCall, reply: MethodChannel.Result) {
        when (call.method) {
            "photos" -> launchPhotos(reply)
            "folder" -> launchFolder(reply)
            "directories" -> reply.success(folders)
            "hasTree" -> reply.success(savedTree != null)
            "rescan" -> savedTree?.let { enumerate(it,reply) } ?: reply.success(-1)
            "remember" -> {
                val tree = selectedTree
                try {
                    if (tree == null) { reply.success(false); return }
                    contentResolver.takePersistableUriPermission(tree, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    forgetExcept(tree)
                    reply.success(true)
                } catch (_: SecurityException) { reply.success(false) }
            }
            "forget" -> { forgetExcept(null); reply.success(null) }
            "read" -> {
                val index = call.arguments as? Int
                if (index == null) reply.error("invalid_argument", "index required", null)
                else read(index, reply)
            }
            "clear" -> {
                handles = emptyList()
                folders = emptyList()
                selectedTree = null
                reply.success(null)
            }
            else -> reply.notImplemented()
        }
    }

    private fun launchPhotos(reply: MethodChannel.Result) {
        if (result != null) {
            reply.error("picker_in_progress", "picker active", null)
            return
        }
        result = reply
        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            putExtra(Intent.EXTRA_LOCAL_ONLY, true)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }, photoRequest)
    }

    private fun launchFolder(reply: MethodChannel.Result) {
        if (result != null) {
            reply.error("picker_in_progress", "picker active", null)
            return
        }
        result = reply
        startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            putExtra(Intent.EXTRA_LOCAL_ONLY, true)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
        }, folderRequest)
    }

    @Deprecated("Deprecated in Android API 30")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != photoRequest && requestCode != folderRequest) return
        val reply = result ?: return
        result = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            reply.success(-1)
            return
        }
        when (requestCode) {
            photoRequest -> {
                handles = selectedUris(data)
                reply.success(handles.size)
            }
            folderRequest -> {
                val tree = data.data
                if (tree == null) {
                    reply.success(-1)
                    return
                }
                enumerate(tree,reply)
            }
            else -> reply.success(-1)
        }
    }

    private fun forgetExcept(keep: Uri?) {
        contentResolver.persistedUriPermissions.filter {
            it.isReadPermission && it.uri != keep && DocumentsContract.isTreeUri(it.uri)
        }.forEach {
            contentResolver.releasePersistableUriPermission(it.uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
    }

    private fun enumerate(tree: Uri, reply: MethodChannel.Result) {
        worker.execute {
            val ranges = mutableListOf<Map<String, Any>>()
            val found = try { recursiveImages(tree, ranges) } catch (_: Exception) {
                runOnUiThread { reply.error("read_folder", "Folder unavailable", null) }
                return@execute
            }
            runOnUiThread {
                selectedTree = tree
                folders = ranges
                handles = found
                reply.success(handles.size)
            }
        }
    }

    private fun selectedUris(intent: Intent): List<Uri> {
        val collected = linkedSetOf<Uri>()
        intent.data?.let(collected::add)
        intent.clipData?.let { clip ->
            for (index in 0 until clip.itemCount) clip.getItemAt(index).uri?.let(collected::add)
        }
        return collected.toList()
    }

    private fun recursiveImages(tree: Uri, ranges: MutableList<Map<String, Any>>): List<Uri> {
        val found = mutableListOf<Uri>()
        val seen = mutableSetOf<String>()
        val root = DocumentsContract.getTreeDocumentId(tree)
        val rootUri = DocumentsContract.buildDocumentUriUsingTree(tree, root)
        val rootName = contentResolver.query(rootUri, arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        } ?: ""
        val queue = ArrayDeque<Pair<String,List<String>>>()
        queue.add(root to listOf(rootName))
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
        )
        while (queue.isNotEmpty()) {
            val (parent, path) = queue.removeFirst()
            val start = found.size
            if (!seen.add(parent)) continue
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, parent)
            contentResolver.query(children, projection, null, null, null)?.use { cursor ->
                val id = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                val name = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                val mime = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
                val size = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
                while (cursor.moveToNext()) {
                    if (id < 0) continue
                    val documentId = cursor.getString(id) ?: continue
                    val type = mime.takeIf { it >= 0 && !cursor.isNull(it) }?.let(cursor::getString)
                    if (type == DocumentsContract.Document.MIME_TYPE_DIR) {
                        val folderName = name.takeIf { it >= 0 }?.let(cursor::getString) ?: ""
                        queue.add(documentId to (path + folderName))
                    } else {
                        val display = name.takeIf { it >= 0 && !cursor.isNull(it) }?.let(cursor::getString) ?: ""
                        val bytes = size.takeIf { it >= 0 && !cursor.isNull(it) }?.let(cursor::getLong) ?: -1L
                        if (bytes <= maxReadBytes.toLong() && supported(display, type)) {
                            found.add(DocumentsContract.buildDocumentUriUsingTree(tree, documentId))
                        }
                    }
                }
            }
            if (found.size > start) {
                ranges.add(mapOf("path" to path, "start" to start, "end" to found.size))
            }
        }
        return found
    }

    private fun supported(name: String, mime: String?): Boolean {
        if (mime in mimeTypes) return true
        return name.substringAfterLast('.', "").lowercase() in extensions
    }

    private fun read(index: Int, reply: MethodChannel.Result) {
        if (index !in handles.indices) {
            reply.success(null)
            return
        }
        val uri = handles[index]
        worker.execute {
            val value = try { contentResolver.openInputStream(uri)?.use(::readAtMostLimit) } catch (_: Exception) { null }
            runOnUiThread { reply.success(value) }
        }
    }

    private fun readAtMostLimit(stream: InputStream): ByteArray? {
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
        var total = 0
        while (true) {
            val count = stream.read(buffer)
            if (count < 0) return output.toByteArray()
            if (total + count > maxReadBytes) return null
            output.write(buffer, 0, count)
            total += count
        }
    }

    override fun onDestroy() {
        result?.success(-1)
        result = null
        handles = emptyList()
        worker.shutdownNow()
        super.onDestroy()
    }
}
