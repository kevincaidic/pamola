package com.example.paloma.services

import android.content.Context
import android.graphics.*
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.widget.ImageView
import android.util.LruCache
import androidx.exifinterface.media.ExifInterface
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

object ImageService {
    private val worker = Executors.newFixedThreadPool(2)
    private val main = Handler(Looper.getMainLooper())
    private val cache = object : LruCache<String, Bitmap>(16 * 1024 * 1024) {
        override fun sizeOf(key: String, value: Bitmap) = value.byteCount
    }
    fun import(context: Context, uri: Uri, callback: (Result<File>) -> Unit) {
        worker.execute {
            val result = runCatching {
                // Some picker/cloud providers return a non-seekable descriptor. Copy through
                // their stream first so every decoder receives a stable local source.
                val original = File.createTempFile("paloma-import-", ".image", context.cacheDir)
                try {
                    val input = context.contentResolver.openInputStream(uri) ?: error("The image provider couldn't open this photograph.")
                    input.use { source -> original.outputStream().use { output ->
                        val chunk=ByteArray(64*1024); var total=0L
                        while(true) {
                            val count=source.read(chunk); if(count<0) break
                            total+=count; require(total<=64L*1024*1024) { "This image is too large. Choose a photograph smaller than 64 MB." }
                            output.write(chunk,0,count)
                        }
                    } }
                    val bitmap = if (Build.VERSION.SDK_INT >= 28) {
                    ImageDecoder.decodeBitmap(ImageDecoder.createSource(original)) { decoder, info, _ ->
                        val scale = minOf(1f, 1600f / maxOf(info.size.width, info.size.height))
                        decoder.setTargetSize(maxOf(1, (info.size.width * scale).toInt()), maxOf(1, (info.size.height * scale).toInt()))
                        decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                    }
                    } else decodeLegacy(context, Uri.fromFile(original))
                    val folder = File(context.filesDir, "scans").apply { mkdirs() }
                    val file = File(folder, "${UUID.randomUUID()}.jpg")
                    try { file.outputStream().use { check(bitmap.compress(Bitmap.CompressFormat.JPEG, 90, it)) } }
                    catch(error: Exception) { file.delete(); throw error }
                    finally { bitmap.recycle() }
                    file
                } finally { original.delete() }
            }
            result.exceptionOrNull()?.let { android.util.Log.w("PalomaImages", "Image import failed", it) }
            main.post { callback(result) }
        }
    }
    private fun decodeLegacy(context: Context, uri: Uri): Bitmap {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        context.contentResolver.openInputStream(uri).use { BitmapFactory.decodeStream(it, null, bounds) }
        require(bounds.outWidth > 0 && bounds.outHeight > 0) { "This image format is not supported by this device." }
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / sample > 1600) sample *= 2
        val raw = context.contentResolver.openInputStream(uri).use { BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample }) }
            ?: error("Unable to read this image. Please choose another photograph.")
        val orientation = context.contentResolver.openInputStream(uri).use { stream ->
            if (stream == null) ExifInterface.ORIENTATION_NORMAL else ExifInterface(stream).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        }
        val matrix = Matrix().apply {
            when (orientation) {
                ExifInterface.ORIENTATION_ROTATE_90 -> postRotate(90f)
                ExifInterface.ORIENTATION_ROTATE_180 -> postRotate(180f)
                ExifInterface.ORIENTATION_ROTATE_270 -> postRotate(270f)
                ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> postScale(-1f, 1f)
                ExifInterface.ORIENTATION_FLIP_VERTICAL -> postScale(1f, -1f)
                ExifInterface.ORIENTATION_TRANSPOSE -> { postRotate(90f); postScale(-1f, 1f) }
                ExifInterface.ORIENTATION_TRANSVERSE -> { postRotate(270f); postScale(-1f, 1f) }
            }
        }
        return Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height, matrix, true).also { if (it !== raw) raw.recycle() }
    }
    fun display(view: ImageView, path: String) {
        view.tag = path
        cache.get(path)?.let { view.setImageBitmap(it); return }
        worker.execute {
            val bitmap = runCatching {
                val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                fun stream() = if (path.startsWith("/" ) || path.contains(":\\")) File(path).inputStream() else view.context.assets.open(path)
                stream().use { BitmapFactory.decodeStream(it, null, options) }
                var sample = 1
                while (maxOf(options.outWidth, options.outHeight) / sample > 1000) sample *= 2
                stream().use { BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample }) }
            }.onFailure { android.util.Log.w("PalomaImages", "Image display failed", it) }.getOrNull()
            if (bitmap != null) { cache.put(path, bitmap); main.post { if (view.tag == path) view.setImageBitmap(bitmap) } }
        }
    }
}
