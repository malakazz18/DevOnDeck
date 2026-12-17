package com.devondeck.devondeck_mobile

import android.app.Activity
import android.content.Intent
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private val pdf = 4181
    private val photo = 4182

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "devondeck/documents")
            .setMethodCallHandler { call, result ->
                if (call.method != "pdf" && call.method != "photo") {
                    result.notImplemented()
                } else if (pending != null) {
                    result.error("busy", "Finish selecting a file first.", null)
                } else {
                    val isPdf = call.method == "pdf"
                    val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = if (isPdf) "application/pdf" else "image/*"
                        if (!isPdf) putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/jpeg", "image/png"))
                    }
                    pending = result
                    try {
                        startActivityForResult(intent, if (isPdf) pdf else photo)
                    } catch (_: Exception) {
                        pending = null
                        result.error("picker", "No app can open this file type.", null)
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pdf && requestCode != photo) return
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        val mb = if (requestCode == pdf) 5 else 10
        Thread {
            try {
                val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                    ?.use { if (it.moveToFirst()) it.getString(0) else null } ?: "resume.pdf"
                val bytes = ByteArrayOutputStream()
                contentResolver.openInputStream(uri)?.use { stream ->
                    val buffer = ByteArray(16384)
                    while (true) {
                        val n = stream.read(buffer)
                        if (n < 0) break
                        if (bytes.size() + n > mb * 1024 * 1024) {
                            runOnUiThread { result.error("size", "Choose a file up to $mb MB.", null) }
                            return@Thread
                        }
                        bytes.write(buffer, 0, n)
                    }
                } ?: throw IOException()
                val file = mapOf("name" to name, "bytes" to bytes.toByteArray())
                runOnUiThread { result.success(file) }
            } catch (_: Exception) {
                runOnUiThread { result.error("file", "Unable to read the selected file.", null) }
            }
        }.start()
    }
}
