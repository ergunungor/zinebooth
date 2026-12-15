package com.ergunungor.zine

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.graphics.PointF
import android.media.ExifInterface
import android.media.FaceDetector
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zine/focus")
            .setMethodCallHandler { call, result ->
                val path = call.arguments as? String
                if (call.method != "faces" || path == null) {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                worker.execute {
                    val point = try { faceCenter(path) } catch (e: Exception) { null }
                    main.post { result.success(point) }
                }
            }
    }

    /**
     * Dart tarafındaki `FocusFinder` için yüz algılama (karar 31). Fotoğrafın küçültülmüş,
     * yönü uygulanmış kopyasında yüzleri bulur; hepsini içine alan alanın merkezini sol
     * üstten 0–1 arası [x, y] olarak döner. Yüz yoksa null. Her şey cihazda.
     */
    private fun faceCenter(path: String): List<Double>? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= 1024) sample *= 2
        val decoded = BitmapFactory.decodeFile(path, BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.RGB_565
        }) ?: return null
        val degrees = when (ExifInterface(path).getAttributeInt(
            ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
            ExifInterface.ORIENTATION_ROTATE_90 -> 90f
            ExifInterface.ORIENTATION_ROTATE_180 -> 180f
            ExifInterface.ORIENTATION_ROTATE_270 -> 270f
            else -> 0f
        }
        val rotated = if (degrees == 0f) decoded else Bitmap.createBitmap(
            decoded, 0, 0, decoded.width, decoded.height, Matrix().apply { postRotate(degrees) }, true)
        // FaceDetector çift genişlik ve RGB_565 ister.
        val even = rotated.width - rotated.width % 2
        val bitmap = Bitmap.createBitmap(rotated, 0, 0, even, rotated.height)
            .copy(Bitmap.Config.RGB_565, false)
        val faces = arrayOfNulls<FaceDetector.Face>(10)
        val count = FaceDetector(bitmap.width, bitmap.height, faces.size).findFaces(bitmap, faces)
        if (count == 0) return null
        var left = Float.MAX_VALUE; var top = Float.MAX_VALUE
        var right = -Float.MAX_VALUE; var bottom = -Float.MAX_VALUE
        val mid = PointF()
        for (i in 0 until count) {
            val face = faces[i] ?: continue
            face.getMidPoint(mid)
            val e = face.eyesDistance()
            // Göz ortasından yaklaşık yüz kutusu: gözler yüzün üst üçte birinde.
            left = minOf(left, mid.x - e); right = maxOf(right, mid.x + e)
            top = minOf(top, mid.y - e); bottom = maxOf(bottom, mid.y + 1.6f * e)
        }
        return listOf(
            ((left + right) / 2 / bitmap.width).toDouble(),
            ((top + bottom) / 2 / bitmap.height).toDouble(),
        )
    }
}
