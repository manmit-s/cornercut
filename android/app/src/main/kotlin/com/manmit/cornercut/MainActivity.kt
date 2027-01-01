package com.manmit.cornercut

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.worldcubeassociation.tnoodle.scrambles.InvalidScrambleException
import org.worldcubeassociation.tnoodle.scrambles.PuzzleRegistry
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val SCRAMBLE_CHANNEL = "com.manmit.cornercut/scramble"
        private const val STORAGE_CHANNEL = "com.manmit.cornercut/storage"
        private const val METHOD_NEXT_3X3 = "next3x3"
        private const val METHOD_NEXT_SCRAMBLE = "nextScramble"
        private const val METHOD_DRAW_SCRAMBLE = "validateAndDrawScramble"
        private const val METHOD_SAVE_TO_BACKUPS = "saveToBackups"
        private const val METHOD_OPEN_URL = "openUrl"
        private const val BACKUP_SUBDIR = "CornerCut/backups"
    }

    private val scrambleExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCRAMBLE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                METHOD_NEXT_3X3 -> {
                    generateScramble("THREE", includeSvg = false, result = result)
                }

                METHOD_NEXT_SCRAMBLE -> {
                    val key = call.argument<String>("event") ?: "THREE"
                    generateScramble(key, includeSvg = true, result = result)
                }

                METHOD_DRAW_SCRAMBLE -> {
                    val key = call.argument<String>("event") ?: "THREE"
                    val scramble = call.argument<String>("scramble")?.trim().orEmpty()
                    if (scramble.isEmpty()) {
                        result.error(
                            "INVALID_SCRAMBLE",
                            "Enter a scramble to preview.",
                            null,
                        )
                        return@setMethodCallHandler
                    }
                    scrambleExecutor.execute {
                        try {
                            val puzzle = PuzzleRegistry.valueOf(key).scrambler
                            val svg = puzzle.drawScramble(scramble, null).toString()
                            mainHandler.post {
                                result.success(svg)
                            }
                        } catch (invalid: InvalidScrambleException) {
                            mainHandler.post {
                                result.error(
                                    "INVALID_SCRAMBLE",
                                    invalid.message ?: "Invalid scramble for this event.",
                                    null,
                                )
                            }
                        } catch (t: Throwable) {
                            mainHandler.post {
                                result.error(
                                    "DRAW_ERROR",
                                    t.message ?: "Could not draw scramble diagram.",
                                    null,
                                )
                            }
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            STORAGE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                METHOD_SAVE_TO_BACKUPS -> {
                    val rawFileName = call.argument<String>("fileName").orEmpty()
                    val fileName = sanitizeBackupFileName(rawFileName)
                    val content = call.argument<String>("content").orEmpty()
                    val mimeType = call.argument<String>("mimeType") ?: "application/json"
                    if (fileName == null) {
                        result.error("INVALID_NAME", "Backup file name is invalid.", null)
                        return@setMethodCallHandler
                    }
                    saveBackupFile(fileName, content, mimeType, result)
                }

                METHOD_OPEN_URL -> {
                    val rawUrl = call.argument<String>("url")?.trim().orEmpty()
                    val uri = Uri.parse(rawUrl)
                    if (uri.scheme?.equals("https", ignoreCase = true) != true ||
                        uri.host.isNullOrBlank()
                    ) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                            addCategory(Intent.CATEGORY_BROWSABLE)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: ActivityNotFoundException) {
                        result.success(false)
                    } catch (_: Throwable) {
                        result.success(false)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun sanitizeBackupFileName(raw: String): String? {
        val base = raw.replace('\\', '/').substringAfterLast('/').trim()
        val cleaned = base.replace(Regex("[\\u0000-\\u001F\\u007F]"), "")
        if (cleaned.isEmpty() || cleaned == "." || cleaned == "..") {
            return null
        }
        return cleaned
    }

    private fun saveBackupFile(
        fileName: String,
        content: String,
        mimeType: String,
        result: MethodChannel.Result,
    ) {
        ioExecutor.execute {
            try {
                val bytes = content.toByteArray(Charsets.UTF_8)
                val displayPath = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val relativePath = "${Environment.DIRECTORY_DOWNLOADS}/$BACKUP_SUBDIR"
                    val values = ContentValues().apply {
                        put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                        put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                        put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
                        put(MediaStore.MediaColumns.IS_PENDING, 1)
                    }
                    val resolver = applicationContext.contentResolver
                    val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                        ?: throw IllegalStateException("Could not create backup file in Downloads.")
                    try {
                        resolver.openOutputStream(uri)?.use { stream ->
                            stream.write(bytes)
                            stream.flush()
                        } ?: throw IllegalStateException("Could not open backup output stream.")
                        values.clear()
                        values.put(MediaStore.MediaColumns.IS_PENDING, 0)
                        resolver.update(uri, values, null, null)
                    } catch (t: Throwable) {
                        resolver.delete(uri, null, null)
                        throw t
                    }
                    "Downloads/$BACKUP_SUBDIR/$fileName"
                } else {
                    @Suppress("DEPRECATION")
                    val downloads = Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_DOWNLOADS,
                    )
                    val backupDir = File(downloads, BACKUP_SUBDIR)
                    if (!backupDir.exists() && !backupDir.mkdirs()) {
                        throw IllegalStateException("Could not create $BACKUP_SUBDIR folder.")
                    }
                    val target = File(backupDir, fileName)
                    if (target.canonicalFile.parentFile != backupDir.canonicalFile) {
                        throw IllegalArgumentException("Invalid backup file name.")
                    }
                    target.writeBytes(bytes)
                    "Downloads/$BACKUP_SUBDIR/$fileName"
                }
                mainHandler.post { result.success(displayPath) }
            } catch (t: Throwable) {
                mainHandler.post {
                    result.error(
                        "BACKUP_SAVE_ERROR",
                        t.message ?: "Failed to save backup file.",
                        null,
                    )
                }
            }
        }
    }

    private fun generateScramble(
        registryKey: String,
        includeSvg: Boolean,
        result: MethodChannel.Result,
    ) {
        scrambleExecutor.execute {
            try {
                val puzzle = PuzzleRegistry.valueOf(registryKey).scrambler
                val scramble = puzzle.generateScramble().trim()
                if (scramble.isEmpty()) {
                    mainHandler.post {
                        result.error(
                            "EMPTY_SCRAMBLE",
                            "TNoodle generated an empty scramble.",
                            null,
                        )
                    }
                    return@execute
                }
                if (!includeSvg) {
                    mainHandler.post { result.success(scramble) }
                    return@execute
                }
                val svg = try {
                    puzzle.drawScramble(scramble, null).toString()
                } catch (_: Throwable) {
                    null
                }
                mainHandler.post {
                    result.success(
                        hashMapOf<String, Any?>(
                            "scramble" to scramble,
                            "svg" to svg,
                        ),
                    )
                }
            } catch (t: Throwable) {
                mainHandler.post {
                    result.error(
                        "SCRAMBLE_ERROR",
                        t.message ?: "Failed to generate scramble for $registryKey.",
                        null,
                    )
                }
            }
        }
    }

    override fun onDestroy() {
        scrambleExecutor.shutdown()
        ioExecutor.shutdown()
        super.onDestroy()
    }
}
