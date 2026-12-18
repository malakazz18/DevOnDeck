
package com.devondeck.devondeck_mobile

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException

class MainActivity : FlutterActivity() {

    private var pending: MethodChannel.Result? = null

    private val pdf = 4181
    private val photo = 4182

    // DEV-13 : enregistrement du CV
    private val savePdf = 4183
    private var pendingSaveBytes: ByteArray? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {

        super.configureFlutterEngine(engine)

        MethodChannel(
            engine.dartExecutor.binaryMessenger,
            "devondeck/documents"
        ).setMethodCallHandler { call, result ->

            if (call.method == "renderCvPage") {
                val bytes = call.argument<ByteArray>("bytes")
                val index = call.argument<Int>("index")
                if (bytes == null || index == null) {
                    result.error("pdf", "Missing PDF page.", null)
                } else {
                    Thread {
                        try {
                            val page = renderCvPage(bytes, index)
                            runOnUiThread { result.success(page) }
                        } catch (_: Exception) {
                            runOnUiThread { result.error("pdf", "Cannot render this page.", null) }
                        }
                    }.start()
                }
                return@setMethodCallHandler
            }

            // Vérifier la méthode demandée
            if (
                call.method != "pdf" &&
                call.method != "photo" &&
                call.method != "savePdf"
            ) {

                result.notImplemented()

            } else if (pending != null) {

                result.error(
                    "busy",
                    "Finish the current file operation first.",
                    null
                )

            } else if (call.method == "savePdf") {

                // =====================================
                // DEV-13 : ENREGISTRER UN PDF
                // =====================================

                val bytes = call.argument<ByteArray>("bytes")

                val filename =
                    call.argument<String>("filename")
                        ?: "candidate-cv.pdf"

                if (bytes == null || bytes.isEmpty()) {

                    result.error(
                        "empty",
                        "The PDF file is empty.",
                        null
                    )

                } else {

                    val intent = Intent(
                        Intent.ACTION_CREATE_DOCUMENT
                    ).apply {

                        addCategory(Intent.CATEGORY_OPENABLE)

                        type = "application/pdf"

                        putExtra(
                            Intent.EXTRA_TITLE,
                            filename
                        )
                    }

                    pending = result
                    pendingSaveBytes = bytes

                    try {

                        startActivityForResult(
                            intent,
                            savePdf
                        )

                    } catch (_: Exception) {

                        pending = null
                        pendingSaveBytes = null

                        result.error(
                            "save",
                            "Unable to open the file save dialog.",
                            null
                        )
                    }
                }

            } else {

                // =====================================
                // IMPORTATION PDF ET PHOTO EXISTANTE
                // =====================================

                val isPdf = call.method == "pdf"

                val intent = Intent(
                    Intent.ACTION_GET_CONTENT
                ).apply {

                    addCategory(Intent.CATEGORY_OPENABLE)

                    type = if (isPdf)
                        "application/pdf"
                    else
                        "image/*"

                    if (!isPdf) {

                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf(
                                "image/jpeg",
                                "image/png"
                            )
                        )
                    }
                }

                pending = result

                try {

                    startActivityForResult(
                        intent,
                        if (isPdf) pdf else photo
                    )

                } catch (_: Exception) {

                    pending = null

                    result.error(
                        "picker",
                        "No app can open this file type.",
                        null
                    )
                }
            }
        }
    }

    private fun renderCvPage(bytes: ByteArray, index: Int): Map<String, Any> {
        // PdfRenderer needs a seekable descriptor. Unlink the private file once open.
        val file = File.createTempFile("cv-", ".pdf", cacheDir)
        val descriptor = try {
            file.writeBytes(bytes)
            ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        } finally {
            file.delete()
        }
        descriptor.use {
            PdfRenderer(it).use { document ->
                document.openPage(index).use { page ->
                    val scale = 2048.0 / maxOf(page.width, page.height).coerceAtLeast(1)
                    val bitmap = Bitmap.createBitmap(
                        (page.width * scale).toInt().coerceAtLeast(1),
                        (page.height * scale).toInt().coerceAtLeast(1),
                        Bitmap.Config.ARGB_8888
                    )
                    try {
                        bitmap.eraseColor(Color.WHITE)
                        page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        val png = ByteArrayOutputStream()
                        bitmap.compress(Bitmap.CompressFormat.PNG, 100, png)
                        return mapOf("image" to png.toByteArray(), "count" to document.pageCount)
                    } finally {
                        bitmap.recycle()
                    }
                }
            }
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ) {

        super.onActivityResult(
            requestCode,
            resultCode,
            data
        )

        if (
            requestCode != pdf &&
            requestCode != photo &&
            requestCode != savePdf
        ) return

        val result = pending ?: return

        pending = null

        val uri = data?.data

        // =====================================
        // DEV-13 : SAUVEGARDER LE CV TELECHARGE
        // =====================================

        if (requestCode == savePdf) {

            val bytes = pendingSaveBytes

            pendingSaveBytes = null

            // L'utilisateur a annulé
            if (
                resultCode != Activity.RESULT_OK ||
                uri == null
            ) {

                result.success(false)
                return
            }

            if (bytes == null) {

                result.error(
                    "empty",
                    "No PDF data available.",
                    null
                )

                return
            }

            // Enregistrer le PDF sans bloquer l'interface
            Thread {

                try {

                    contentResolver
                        .openOutputStream(uri, "w")
                        ?.use { stream ->

                            stream.write(bytes)
                            stream.flush()

                        } ?: throw IOException()

                    runOnUiThread {

                        result.success(true)
                    }

                } catch (_: Exception) {

                    runOnUiThread {

                        result.error(
                            "save",
                            "Unable to save the PDF file.",
                            null
                        )
                    }
                }

            }.start()

            return
        }

        // =====================================
        // IMPORTATION PDF ET PHOTO EXISTANTE
        // =====================================

        if (
            resultCode != Activity.RESULT_OK ||
            uri == null
        ) {

            result.success(null)
            return
        }

        val mb = if (requestCode == pdf) 5 else 10

        Thread {

            try {

                val name = contentResolver.query(
                    uri,
                    arrayOf(OpenableColumns.DISPLAY_NAME),
                    null,
                    null,
                    null
                )?.use {

                    if (it.moveToFirst())
                        it.getString(0)
                    else
                        null

                } ?: "resume.pdf"

                val bytes = ByteArrayOutputStream()

                contentResolver
                    .openInputStream(uri)
                    ?.use { stream ->

                        val buffer = ByteArray(16384)

                        while (true) {

                            val n = stream.read(buffer)

                            if (n < 0) break

                            if (
                                bytes.size() + n >
                                mb * 1024 * 1024
                            ) {

                                runOnUiThread {

                                    result.error(
                                        "size",
                                        "Choose a file up to $mb MB.",
                                        null
                                    )
                                }

                                return@Thread
                            }

                            bytes.write(
                                buffer,
                                0,
                                n
                            )
                        }

                    } ?: throw IOException()

                val file = mapOf(
                    "name" to name,
                    "bytes" to bytes.toByteArray()
                )

                runOnUiThread {

                    result.success(file)
                }

            } catch (_: Exception) {

                runOnUiThread {

                    result.error(
                        "file",
                        "Unable to read the selected file.",
                        null
                    )
                }
            }

        }.start()
    }
}
