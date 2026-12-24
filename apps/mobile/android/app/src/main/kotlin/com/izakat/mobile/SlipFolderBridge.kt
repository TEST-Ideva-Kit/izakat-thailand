package com.izakat.mobile

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Provides scoped, persistent access to one CEO-selected folder of incoming slips.
 *
 * The Storage Access Framework URI is intentionally the only Android storage capability
 * retained here. No broad media or external-storage permission is requested.
 */
class SlipFolderBridge(context: Context) {
    companion object {
        const val channelName = "com.izakat.mobile/slip_folder"

        private const val preferencesName = "slip_folder"
        private const val treeUriKey = "tree_uri"
        private const val automaticKey = "automatic"
        private const val localExternalStorageAuthority = "com.android.externalstorage.documents"
        private const val maxReadBytes = 15 * 1024 * 1024

        private val imageExtensions = setOf("heic", "heif", "jpeg", "jpg", "png", "webp")
        private val imageMimeTypes = setOf("image/heic", "image/heif", "image/jpeg", "image/png", "image/webp")
    }

    private data class Candidate(
        val id: String,
        val name: String,
        val modified: Long,
        val size: Long,
    )

    private val appContext = context.applicationContext
    private val resolver = appContext.contentResolver
    private val preferences = appContext.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingFolderResult: MethodChannel.Result? = null

    fun chooseFolder(
        launch: (Intent) -> Unit,
        result: MethodChannel.Result,
    ) {
        if (pendingFolderResult != null) {
            result.error("folder_picker_in_progress", "A folder picker is already open.", null)
            return
        }

        pendingFolderResult = result
        launch(
            Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            },
        )
    }

    fun onFolderSelection(selectionSucceeded: Boolean, data: Intent?) {
        val result = pendingFolderResult ?: return
        pendingFolderResult = null
        val treeUri = data?.data
        if (!selectionSucceeded || treeUri == null || treeUri.authority != localExternalStorageAuthority) {
            result.success(false)
            return
        }

        try {
            // ACTION_OPEN_DOCUMENT_TREE supplies this read grant when the provider permits it.
            resolver.takePersistableUriPermission(treeUri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            val previous = selectedTreeUri()
            preferences.edit().putString(treeUriKey, treeUri.toString()).apply()
            if (previous != null && previous != treeUri) {
                try {
                    resolver.releasePersistableUriPermission(previous, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                } catch (_: SecurityException) {
                    // The old grant has already been withdrawn.
                }
            }
            result.success(true)
        } catch (_: SecurityException) {
            result.success(false)
        }
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasFolder" -> execute(result) { selectedTreeUri() != null }
            "readAutomatic" -> execute(result) { preferences.getBoolean(automaticKey, true) }
            "writeAutomatic" -> {
                val enabled = call.argument<Boolean>("enabled")
                if (enabled == null) {
                    result.error("invalid_argument", "writeAutomatic requires a boolean.", null)
                } else {
                    preferences.edit().putBoolean(automaticKey, enabled).apply()
                    result.success(null)
                }
            }
            "candidates" -> execute(result) {
                selectedTreeUri()?.let(::safeDirectImageCandidates)?.map { it.asChannelMap() }
                    ?: emptyList()
            }
            "read" -> {
                val id = call.argument<String>("id")
                if (id.isNullOrBlank()) {
                    result.error("invalid_argument", "read requires a non-empty candidate id.", null)
                } else {
                    execute(result) { readCandidate(id) }
                }
            }
            else -> result.notImplemented()
        }
    }

    fun close() {
        pendingFolderResult?.success(false)
        pendingFolderResult = null
        executor.shutdownNow()
    }

    private fun <T> execute(result: MethodChannel.Result, operation: () -> T) {
        executor.execute {
            val value = try {
                operation()
            } catch (_: Exception) {
                null
            }
            mainHandler.post { result.success(value) }
        }
    }

    private fun selectedTreeUri(): Uri? {
        val storedUri = preferences.getString(treeUriKey, null) ?: return null
        val treeUri = try {
            Uri.parse(storedUri)
        } catch (_: IllegalArgumentException) {
            clearStoredTreeUri()
            return null
        }

        if (treeUri.authority != localExternalStorageAuthority) {
            clearStoredTreeUri()
            return null
        }

        val isReadable = resolver.persistedUriPermissions.any { permission ->
            permission.uri == treeUri && permission.isReadPermission
        }
        if (!isReadable) {
            clearStoredTreeUri()
            return null
        }
        return treeUri
    }

    private fun clearStoredTreeUri() {
        preferences.edit().remove(treeUriKey).apply()
    }

    private fun directImageCandidates(treeUri: Uri): List<Candidate> {
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
            DocumentsContract.Document.COLUMN_SIZE,
        )
        val parentId = DocumentsContract.getTreeDocumentId(treeUri)
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentId)
        val candidates = mutableListOf<Candidate>()

        resolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            val idColumn = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameColumn = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            val mimeColumn = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
            val modifiedColumn = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
            val sizeColumn = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)

            while (cursor.moveToNext()) {
                if (idColumn < 0 || nameColumn < 0) continue
                val name = cursor.getString(nameColumn) ?: continue
                val mimeType = mimeColumn.takeIf { it >= 0 }?.let(cursor::getString)
                if (!isSupportedImage(name, mimeType)) continue

                candidates += Candidate(
                    id = cursor.getString(idColumn),
                    name = name,
                    modified = modifiedColumn.takeIf { it >= 0 && !cursor.isNull(it) }
                        ?.let(cursor::getLong) ?: 0L,
                    size = sizeColumn.takeIf { it >= 0 && !cursor.isNull(it) }
                        ?.let(cursor::getLong) ?: 0L,
                )
            }
        }
        return candidates.sortedByDescending(Candidate::modified)
    }

    private fun safeDirectImageCandidates(treeUri: Uri): List<Candidate> = try {
        directImageCandidates(treeUri)
    } catch (_: SecurityException) {
        emptyList()
    } catch (_: IllegalArgumentException) {
        emptyList()
    }

    private fun isSupportedImage(name: String, mimeType: String?): Boolean {
        if (mimeType in imageMimeTypes) return true
        val extension = name.substringAfterLast('.', "").lowercase()
        return extension in imageExtensions
    }

    private fun readCandidate(id: String): ByteArray? {
        val treeUri = selectedTreeUri() ?: return null
        val candidate = safeDirectImageCandidates(treeUri).firstOrNull { it.id == id } ?: return null
        if (candidate.size > maxReadBytes) return null

        val documentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, candidate.id)
        return resolver.openInputStream(documentUri)?.use(::readAtMostLimit)
    }

    private fun readAtMostLimit(stream: InputStream): ByteArray? {
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
        var total = 0
        while (true) {
            val bytesRead = stream.read(buffer)
            if (bytesRead < 0) return output.toByteArray()
            if (total + bytesRead > maxReadBytes) return null
            output.write(buffer, 0, bytesRead)
            total += bytesRead
        }
    }

    private fun Candidate.asChannelMap(): Map<String, Any> = mapOf(
        "id" to id,
        "name" to name,
        "modified" to modified,
        "size" to size,
    )
}
