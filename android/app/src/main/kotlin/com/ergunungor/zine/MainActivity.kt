package com.ergunungor.zine

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.graphics.PointF
import android.media.ExifInterface
import android.media.FaceDetector
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    // Albüm yedeği (karar 40): seçilen ya da "Birlikte aç" ile gelen dosya önce uygulamanın
    // önbelleğine kopyalanır; Dart yolu `pending` ile alır (soğuk açılışta kaybolmaz).
    private var backup: MethodChannel? = null
    private var pendingBackup: String? = null
    private var pickResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) receiveBackup(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        receiveBackup(intent)
    }

    private fun receiveBackup(intent: Intent?) {
        if (intent?.action != Intent.ACTION_VIEW) return
        val uri = intent.data ?: return
        worker.execute {
            val path = copyToCache(uri)
            main.post {
                pendingBackup = path
                backup?.invokeMethod("open", null)
            }
        }
    }

    @Suppress("OVERRIDE_DEPRECATION", "DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_BACKUP) return
        val result = pickResult ?: return
        pickResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        worker.execute {
            val path = copyToCache(uri)
            main.post { result.success(path) }
        }
    }

    private fun copyToCache(uri: Uri): String? = try {
        val target = File(cacheDir, "import-${UUID.randomUUID()}.zinebooth")
        contentResolver.openInputStream(uri)?.use { input ->
            target.outputStream().use { input.copyTo(it) }
        } ?: throw IllegalStateException("okunamadı")
        target.path
    } catch (e: Exception) {
        null
    }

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
        backup = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zine/backup").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "pick" -> {
                        if (pickResult != null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        pickResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, PICK_BACKUP)
                    }
                    "pending" -> {
                        result.success(pendingBackup)
                        pendingBackup = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private companion object {
        const val PICK_BACKUP = 4021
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
