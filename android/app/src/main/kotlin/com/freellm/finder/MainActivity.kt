package com.freellm.finder

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The app's single activity.
 *
 * It carries the native seams the Dart side needs: [WindowManager
 * .FLAG_SECURE] stops screenshots and the recents thumbnail on the keys
 * screen, and the Android document picker saves and opens backup files
 * wherever the user chooses, with no storage permission. Everything else
 * the app does is Dart.
 */
class MainActivity : FlutterActivity() {
    private val secureWindowChannel = "com.freellm.finder/secure_window"
    private val backupFileChannel = "com.freellm.finder/backup_file"

    private var pendingSave: MethodChannel.Result? = null
    private var pendingSaveContent: String? = null
    private var pendingOpen: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, secureWindowChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // The flag is added or cleared while the screen is open.
                    "setSecure" -> {
                        val secure = call.argument<Boolean>("secure") ?: false
                        if (secure) {
                            window.setFlags(
                                WindowManager.LayoutParams.FLAG_SECURE,
                                WindowManager.LayoutParams.FLAG_SECURE,
                            )
                        } else {
                            window.clearFlags(
                                WindowManager.LayoutParams.FLAG_SECURE,
                            )
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, backupFileChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveTextFile" -> {
                        val fileName = call.argument<String>("fileName")
                            ?: "freellm-backup.json"
                        pendingSave = result
                        pendingSaveContent = call.argument<String>("content") ?: ""
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        startActivityForResult(intent, REQUEST_SAVE)
                    }
                    "openTextFile" -> {
                        pendingOpen = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        startActivityForResult(intent, REQUEST_OPEN)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val uri: Uri? = if (resultCode == Activity.RESULT_OK) data?.data else null
        when (requestCode) {
            REQUEST_SAVE -> {
                val result = pendingSave
                val content = pendingSaveContent
                pendingSave = null
                pendingSaveContent = null
                if (result == null) return
                if (uri == null || content == null) {
                    result.success(false)
                    return
                }
                try {
                    contentResolver.openOutputStream(uri, "wt")?.use { stream ->
                        stream.write(content.toByteArray(Charsets.UTF_8))
                    } ?: throw IllegalStateException("no output stream")
                    result.success(true)
                } catch (error: Exception) {
                    result.error("save_failed", error.message, null)
                }
            }
            REQUEST_OPEN -> {
                val result = pendingOpen
                pendingOpen = null
                if (result == null) return
                if (uri == null) {
                    result.success(null)
                    return
                }
                try {
                    val text = contentResolver.openInputStream(uri)?.use { stream ->
                        stream.readBytes().toString(Charsets.UTF_8)
                    } ?: throw IllegalStateException("no input stream")
                    result.success(text)
                } catch (error: Exception) {
                    result.error("open_failed", error.message, null)
                }
            }
        }
    }

    companion object {
        private const val REQUEST_SAVE = 4101
        private const val REQUEST_OPEN = 4102
    }
}
