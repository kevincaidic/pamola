package com.example.paloma.services

import android.content.Context
import androidx.camera.core.*
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import java.io.File

/** Lifecycle-bound CameraX adapter. Gallery uses the platform PickVisualMedia contract. */
class CameraGalleryService(private val context: Context) {
    private var provider: ProcessCameraProvider? = null
    private var capture: ImageCapture? = null
    private var camera: Camera? = null
    private var disposed = false
    private var generation = 0
    var front = false
    var flash = false
    val hasFlash get() = camera?.cameraInfo?.hasFlashUnit() == true
    val canSwitch get() = runCatching {
        provider?.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA) == true && provider?.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA) == true
    }.getOrDefault(false)
    fun bind(owner: LifecycleOwner, view: PreviewView, callback: (Result<Unit>) -> Unit) {
        val request = ++generation
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({
            if (disposed || request != generation) return@addListener
            val result = runCatching {
                val cameraProvider = future.get().also { provider = it }
                val preferred = if (front) CameraSelector.DEFAULT_FRONT_CAMERA else CameraSelector.DEFAULT_BACK_CAMERA
                val selector = if (cameraProvider.hasCamera(preferred)) preferred else {
                    val fallback = if (front) CameraSelector.DEFAULT_BACK_CAMERA else CameraSelector.DEFAULT_FRONT_CAMERA
                    check(cameraProvider.hasCamera(fallback)) { "No camera is available on this device." }
                    front = !front; fallback
                }
                cameraProvider.unbindAll()
                val preview = Preview.Builder().build().apply { setSurfaceProvider(view.surfaceProvider) }
                val photo = ImageCapture.Builder().setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY)
                    .setTargetRotation(view.display?.rotation ?: 0).build().also { capture = it }
                camera = cameraProvider.bindToLifecycle(owner, selector, preview, photo)
                if (!hasFlash) flash = false
                photo.flashMode = if (flash) ImageCapture.FLASH_MODE_ON else ImageCapture.FLASH_MODE_OFF
            }
            callback(result)
        }, ContextCompat.getMainExecutor(context))
    }
    fun toggleFlash() { if (hasFlash) { flash = !flash; capture?.flashMode = if (flash) ImageCapture.FLASH_MODE_ON else ImageCapture.FLASH_MODE_OFF } }
    fun capture(callback: (Result<File>) -> Unit) {
        val current = capture ?: run { callback(Result.failure(IllegalStateException("Camera is not ready. Please retry."))); return }
        val file = File(context.cacheDir, "capture-${System.currentTimeMillis()}.jpg")
        current.takePicture(ImageCapture.OutputFileOptions.Builder(file).build(), ContextCompat.getMainExecutor(context), object : ImageCapture.OnImageSavedCallback {
            override fun onImageSaved(result: ImageCapture.OutputFileResults) { callback(Result.success(file)) }
            override fun onError(error: ImageCaptureException) { file.delete(); callback(Result.failure(error)) }
        })
    }
    fun unbind() { generation++; provider?.unbindAll(); camera = null; capture = null }
    fun close() { disposed = true; unbind() }
}
