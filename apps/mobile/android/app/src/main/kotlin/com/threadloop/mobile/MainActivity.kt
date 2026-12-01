package com.threadloop.mobile

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.threadloop.mobile/pdf"
        ).setMethodCallHandler { call, result ->
            if (call.method == "renderPage") {
                val path = call.argument<String>("path")
                val pageIndex = call.argument<Int>("pageIndex") ?: 0
                if (path.isNullOrEmpty()) {
                    result.error("INVALID_PATH", "PDF path is empty", null)
                    return@setMethodCallHandler
                }
                try {
                    val file = File(path)
                    if (!file.exists()) {
                        result.error("NOT_FOUND", "PDF file does not exist", null)
                        return@setMethodCallHandler
                    }
                    val pfd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
                    pfd.use { descriptor ->
                        PdfRenderer(descriptor).use { renderer ->
                            val count = renderer.pageCount
                            val safeIndex = pageIndex.coerceIn(0, (count - 1).coerceAtLeast(0))
                            renderer.openPage(safeIndex).use { page ->
                                val scale = 2
                                val width = (page.width * scale).coerceAtLeast(1)
                                val height = (page.height * scale).coerceAtLeast(1)
                                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                                val canvas = Canvas(bitmap)
                                canvas.drawColor(Color.WHITE)
                                page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                val stream = ByteArrayOutputStream()
                                bitmap.compress(Bitmap.CompressFormat.PNG, 95, stream)
                                bitmap.recycle()
                                result.success(
                                    mapOf(
                                        "bytes" to stream.toByteArray(),
                                        "pageCount" to count
                                    )
                                )
                            }
                        }
                    }
                } catch (e: Exception) {
                    result.error("PDF_RENDER_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
