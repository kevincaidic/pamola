package com.example.paloma.screens

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.*
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.view.*
import android.widget.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import com.example.paloma.services.CameraGalleryService
import com.example.paloma.widgets.*

class CameraActivity : AppCompatActivity() {
    private lateinit var ui: Ui
    private lateinit var service: CameraGalleryService
    private lateinit var preview: PreviewView
    private lateinit var errorPanel: FrameLayout
    private lateinit var capture: View
    private lateinit var flash: ImageButton
    private lateinit var switch: ImageButton
    private lateinit var controls: LinearLayout
    private var initialized = false
    private var opening = false
    private val permission = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) bind() else showError("Camera permission is needed", "Allow camera access to take a plant photograph. You can also select a photograph from your gallery.", !shouldShowRequestPermissionRationale(Manifest.permission.CAMERA))
    }
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightStatusBars = false
        ui = Ui(this); service = CameraGalleryService(this)
        service.front = state?.getBoolean("front") ?: false
        val root = FrameLayout(this).apply { setBackgroundColor(Palette.forest) }
        preview = PreviewView(this).apply { implementationMode = PreviewView.ImplementationMode.COMPATIBLE }
        root.addView(preview, FrameLayout.LayoutParams(-1, -1))
        root.addView(FramingGuide(this), FrameLayout.LayoutParams(-1, -1))
        val overlay = ui.column(20).also { controls = it }
        ViewCompat.setOnApplyWindowInsetsListener(overlay) { v, insets ->
            val safe = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            v.setPadding(ui.dp(20) + safe.left, ui.dp(16) + safe.top, ui.dp(20) + safe.right, ui.dp(24) + safe.bottom)
            insets
        }
        val top = ui.row()
        top.addView(ui.iconButton("back", "Back", Color.WHITE) { finish() })
        top.addView(ui.text("Scan Plant", 19f, Color.WHITE, true).apply { gravity = Gravity.CENTER; layoutParams = LinearLayout.LayoutParams(0, -2, 1f) })
        flash = ui.iconButton("flash", "Flash off", Color.WHITE) {
            service.toggleFlash(); flash.contentDescription = if (service.flash) "Flash on" else "Flash off"
            flash.background = ui.background(if (service.flash) Palette.green else Color.TRANSPARENT, 24)
        }
        top.addView(flash); overlay.addView(top)
        overlay.addView(ui.text("Place the plant inside the frame.", 14f, Color.WHITE).apply { gravity = Gravity.CENTER })
        overlay.addView(View(this), LinearLayout.LayoutParams(-1, 0, 1f))
        overlay.addView(ui.text("Keep the leaves clear and in good light", 13f, Color.WHITE).apply { gravity = Gravity.CENTER })
        overlay.addView(ui.gap(20))
        val bottom = ui.row().apply { gravity = Gravity.CENTER }
        bottom.addView(ui.iconButton("image", "Upload from Gallery", Color.WHITE) { gallery() })
        capture = FrameLayout(this).apply {
            contentDescription = "Capture plant photograph"; isFocusable = true
            background = ui.background(Color.WHITE, 44)
            layoutParams = LinearLayout.LayoutParams(ui.dp(80), ui.dp(80)).apply { setMargins(ui.dp(36), 0, ui.dp(36), 0) }
            addView(View(this@CameraActivity).apply { background = ui.background(Palette.sage, 34) }, FrameLayout.LayoutParams(ui.dp(64), ui.dp(64), Gravity.CENTER))
            setOnClickListener {
                isEnabled = false
                service.capture { result ->
                    isEnabled = true
                    result.onSuccess { file -> setResult(RESULT_OK, Intent().putExtra("image", file.absolutePath)); finish() }
                        .onFailure { showError("Couldn't capture the photo", "Please try again, or choose a photograph from the gallery.") }
                }
            }
        }
        bottom.addView(capture)
        switch = ui.iconButton("switch", "Switch camera", Color.WHITE) { service.front = !service.front; bind() }
        bottom.addView(switch); overlay.addView(bottom)
        root.addView(overlay, FrameLayout.LayoutParams(-1, -1))
        errorPanel = FrameLayout(this).apply { visibility = View.GONE; setBackgroundColor(Palette.ivory) }
        root.addView(errorPanel, FrameLayout.LayoutParams(-1, -1))
        setContentView(root)
        if (hasPermission()) bind() else {
            val prefs = getSharedPreferences("camera-permission", MODE_PRIVATE)
            if (!prefs.getBoolean("requested", false)) {
                prefs.edit().putBoolean("requested", true).apply()
                permission.launch(Manifest.permission.CAMERA)
            } else showError("Allow camera access", "Take a new photograph by allowing camera permission, or upload from your gallery.", !shouldShowRequestPermissionRationale(Manifest.permission.CAMERA))
        }
    }
    private fun hasPermission() = ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
    override fun onResume() { super.onResume(); if (::service.isInitialized && hasPermission() && !initialized && !opening) bind() }
    private fun bind() {
        if (opening || isFinishing) return
        opening = true; initialized = false
        controls.visibility = View.VISIBLE
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightStatusBars = false
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightNavigationBars = false
        errorPanel.visibility = View.GONE; capture.isEnabled = false
        service.bind(this, preview) { result ->
            opening = false
            if (isFinishing || isDestroyed) return@bind
            result.onSuccess { initialized = true; capture.isEnabled = true; flash.isEnabled = service.hasFlash; flash.alpha = if(service.hasFlash) 1f else .3f; switch.isEnabled = service.canSwitch; switch.alpha = if(service.canSwitch) 1f else .3f }
                .onFailure { showError("Camera isn't available", "We couldn't start the camera. Retry, or use a photograph from your gallery.") }
        }
    }
    private fun gallery() { setResult(RESULT_OK, Intent().putExtra("gallery", true)); finish() }
    private fun showError(title: String, message: String, permanent: Boolean = false) {
        controls.visibility = View.GONE
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightStatusBars = true
        WindowCompat.getInsetsController(window,window.decorView).isAppearanceLightNavigationBars = true
        service.unbind()
        initialized = false; errorPanel.removeAllViews(); errorPanel.visibility = View.VISIBLE
        val content = ui.column(24)
        content.addView(ui.iconButton("back", "Back") { finish() }); content.addView(ui.gap(24))
        content.addView(ui.empty("camera", title, message)); content.addView(ui.gap())
        content.addView(ui.button(if(permanent) "Open App Settings" else "Retry Camera", "camera") {
            if (permanent) startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
            else if (hasPermission()) bind() else permission.launch(Manifest.permission.CAMERA)
        })
        content.addView(ui.gap(12)); content.addView(ui.button("Upload from Gallery", "image", false) { gallery() })
        errorPanel.addView(ui.scroll(content), FrameLayout.LayoutParams(-1, -1).apply { topMargin = ui.dp(36); bottomMargin = ui.dp(24) })
    }
    override fun onSaveInstanceState(out: Bundle) { out.putBoolean("front", service.front); super.onSaveInstanceState(out) }
    override fun onDestroy() { service.close(); super.onDestroy() }
}

private class FramingGuide(context: android.content.Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    override fun onDraw(canvas: Canvas) {
        val size = minOf(width * .82f, height * .52f)
        val frame = RectF((width-size)/2, (height-size)/2, (width+size)/2, (height+size)/2)
        val shade = Path().apply { fillType = Path.FillType.EVEN_ODD; addRect(0f,0f,width.toFloat(),height.toFloat(),Path.Direction.CW); addRoundRect(frame,32f,32f,Path.Direction.CW) }
        paint.color = Color.argb(95, 0, 20, 10); paint.style = Paint.Style.FILL; canvas.drawPath(shade,paint)
        paint.color = Color.argb(210, 255, 255, 255); paint.style = Paint.Style.STROKE; paint.strokeWidth = 3f; canvas.drawRoundRect(frame,32f,32f,paint)
    }
}
