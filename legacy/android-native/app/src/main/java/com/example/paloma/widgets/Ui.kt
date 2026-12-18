package com.example.paloma.widgets

import android.content.Context
import android.graphics.*
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.content.res.ColorStateList
import android.view.Gravity
import android.view.View
import android.widget.*
import androidx.core.graphics.PathParser
import com.google.android.material.button.MaterialButton
import com.example.paloma.services.ImageService

object Palette {
    val ivory = Color.rgb(247, 248, 242)
    val forest = Color.rgb(24, 61, 50)
    val green = Color.rgb(66, 122, 91)
    val sage = Color.rgb(228, 236, 221)
    val ink = Color.rgb(36, 51, 44)
    val muted = Color.rgb(113, 128, 118)
    val border = Color.rgb(220, 227, 215)
    val amber = Color.rgb(139, 99, 39)
    val amberBg = Color.rgb(250, 241, 221)
}

class Ui(val context: Context) {
    fun dp(value: Int) = (value * context.resources.displayMetrics.density + .5f).toInt()
    fun background(color: Int, radius: Int = 20, stroke: Boolean = false) = GradientDrawable().apply {
        setColor(color); cornerRadius = dp(radius).toFloat()
        if (stroke) setStroke(dp(1), Palette.border)
    }
    fun column(padding: Int = 0) = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(padding), dp(padding), dp(padding), dp(padding))
        layoutParams = LinearLayout.LayoutParams(-1, -2)
    }
    fun row() = LinearLayout(context).apply {
        orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
        layoutParams = LinearLayout.LayoutParams(-1, -2)
    }
    fun text(value: String, size: Float = 15f, color: Int = Palette.ink, bold: Boolean = false) = TextView(context).apply {
        text = value; textSize = size; setTextColor(color)
        typeface = Typeface.create("sans-serif", if (bold) Typeface.BOLD else Typeface.NORMAL)
        setLineSpacing(dp(3).toFloat(), 1.05f)
        layoutParams = LinearLayout.LayoutParams(-1, -2)
    }
    fun label(value: String) = text(value.uppercase(), 11f, Palette.green, true).apply { letterSpacing = .13f }
    fun gap(height: Int = 16) = View(context).apply { layoutParams = LinearLayout.LayoutParams(1, dp(height)) }
    fun card(color: Int = Color.WHITE, padding: Int = 20) = column(padding).apply {
        background = background(color, 24, color == Color.WHITE)
        elevation = if (color == Color.WHITE) dp(1).toFloat() else 0f
    }
    fun button(title: String, iconName: String? = null, primary: Boolean = true, action: () -> Unit) = MaterialButton(context).apply {
        text = title; isAllCaps = false; textSize = 14f; letterSpacing = 0f
        setTextColor(if (primary) Color.WHITE else Palette.forest)
        backgroundTintList = ColorStateList.valueOf(if (primary) Palette.green else Palette.sage)
        cornerRadius = dp(16); minHeight = dp(52)
        insetTop = 0; insetBottom = 0
        setPadding(dp(16), dp(12), dp(16), dp(12))
        layoutParams = LinearLayout.LayoutParams(-1, -2)
        iconName?.let { icon = LineIcon(it, if (primary) Color.WHITE else Palette.forest); iconTint = ColorStateList.valueOf(if(primary) Color.WHITE else Palette.forest); iconSize = dp(20); iconPadding = dp(10) }
        setOnClickListener { action() }
    }
    fun iconButton(name: String, description: String, color: Int = Palette.forest, action: () -> Unit) = ImageButton(context).apply {
        setImageDrawable(LineIcon(name, color)); contentDescription = description
        scaleType = ImageView.ScaleType.FIT_CENTER
        background = RippleDrawable(ColorStateList.valueOf(Palette.sage), background(Color.TRANSPARENT, 24), background(Color.WHITE, 24))
        setPadding(dp(12), dp(12), dp(12), dp(12))
        layoutParams = LinearLayout.LayoutParams(dp(48), dp(48))
        setOnClickListener { action() }
    }
    fun chip(value: String, warning: Boolean = false) = text(value, 12f, if (warning) Palette.amber else Palette.green, true).apply {
        background = background(if (warning) Palette.amberBg else Palette.sage, 10)
        setPadding(dp(12), dp(7), dp(12), dp(7))
        layoutParams = LinearLayout.LayoutParams(-2, -2)
    }
    fun note(value: String, warning: Boolean = false) = text(value, 13f, if (warning) Palette.amber else Palette.muted).apply {
        background = background(if (warning) Palette.amberBg else Palette.sage, 16)
        setPadding(dp(16), dp(14), dp(16), dp(14))
    }
    fun image(path: String?, height: Int, description: String) = ImageView(context).apply {
        layoutParams = LinearLayout.LayoutParams(-1, dp(height))
        scaleType = ImageView.ScaleType.CENTER_CROP; contentDescription = description
        background = background(Palette.sage, 20); clipToOutline = true
        setImageDrawable(LineIcon("leaf", Palette.green))
        if (path != null) ImageService.display(this, path)
    }
    fun scroll(content: View) = ScrollView(context).apply {
        isFillViewport = true; clipToPadding = false; isVerticalScrollBarEnabled = false
        addView(content, FrameLayout.LayoutParams(-1, -2))
    }
    fun empty(icon: String, title: String, body: String, actionLabel: String? = null, action: (() -> Unit)? = null): LinearLayout = card(Palette.sage, 24).apply {
        addView(ImageView(context).apply { setImageDrawable(LineIcon(icon, Palette.green)); layoutParams = LinearLayout.LayoutParams(dp(44), dp(44)) })
        addView(gap()); addView(text(title, 20f, Palette.forest, true)); addView(gap(8)); addView(text(body, 14f, Palette.muted))
        if (actionLabel != null && action != null) { addView(gap()); addView(button(actionLabel, action = action)) }
    }
    fun brand(): LinearLayout = row().apply {
        addView(ImageView(context).apply { setImageDrawable(LineIcon("leaf", Palette.green)); layoutParams = LinearLayout.LayoutParams(dp(30), dp(30)) })
        addView(text("PALOMA", 16f, Palette.forest, true).apply { letterSpacing = .18f; setPadding(dp(10), 0, 0, 0) })
    }
}

/** A single restrained, rounded line icon family. Paths use a 24 × 24 viewport. */
class LineIcon(private val name: String, private val tint: Int) : Drawable() {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 1.7f; strokeCap = Paint.Cap.ROUND; strokeJoin = Paint.Join.ROUND; color = tint }
    override fun draw(canvas: Canvas) {
        val save = canvas.save()
        canvas.translate(bounds.left.toFloat(), bounds.top.toFloat())
        canvas.scale(bounds.width() / 24f, bounds.height() / 24f)
        paths[name].orEmpty().forEach { path -> PathParser.createPathFromPathData(path)?.let { canvas.drawPath(it, paint) } }
        canvas.restoreToCount(save)
    }
    override fun setAlpha(alpha: Int) { paint.alpha = alpha }
    override fun setColorFilter(filter: ColorFilter?) { paint.colorFilter = filter }
    @Deprecated("Android Drawable API") override fun getOpacity() = PixelFormat.TRANSLUCENT
    override fun getIntrinsicWidth() = 24
    override fun getIntrinsicHeight() = 24
    companion object {
        val paths = mapOf(
            "leaf" to listOf("M20,3 C9,1 3,7 5,14 C8,23 20,20 20,3 Z", "M3,22 L15,9 M8,17 L8,10 M12,13 L17,13"),
            "home" to listOf("M3,10 L12,3 L21,10 M5,9 L5,21 L10,21 L10,14 L14,14 L14,21 L19,21 L19,9"),
            "book" to listOf("M12,5 C8,2 4,3 2,4 L2,20 C6,18 9,19 12,21 C15,19 18,18 22,20 L22,4 C18,3 15,2 12,5 L12,21"),
            "history" to listOf("M3,11 A9,9 0,1 1,5,18 M3,4 L3,11 L10,11 M12,7 L12,12 L15,15"),
            "settings" to listOf("M4,7 L20,7 M4,17 L20,17 M9,4 L9,10 M16,14 L16,20"),
            "camera" to listOf("M3,7 L7,7 L9,4 L15,4 L17,7 L21,7 L21,20 L3,20 Z", "M16,13 A4,4 0,1 1,8,13 A4,4 0,1 1,16,13"),
            "image" to listOf("M3,3 L21,3 L21,21 L3,21 Z M3,17 L9,11 L14,16 L17,13 L21,17", "M16,7 A1,1 0,1 1,14,7 A1,1 0,1 1,16,7"),
            "bookmark" to listOf("M6,3 L18,3 L18,21 L12,17 L6,21 Z"),
            "saved" to listOf("M6,3 L18,3 L18,21 L12,17 L6,21 Z M9,8 L11,10 L15,6"),
            "back" to listOf("M20,12 L4,12 M10,6 L4,12 L10,18"),
            "arrow" to listOf("M4,12 L20,12 M14,6 L20,12 L14,18"),
            "close" to listOf("M6,6 L18,18 M18,6 L6,18"),
            "search" to listOf("M18,10 A7,7 0,1 1,4,10 A7,7 0,1 1,18,10 M16,16 L21,21"),
            "voice" to listOf("M3,9 L7,9 L12,5 L12,19 L7,15 L3,15 Z M16,8 C19,10 19,14 16,16 M19,5 C24,9 24,15 19,19"),
            "cube" to listOf("M12,2 L22,7 L22,17 L12,22 L2,17 L2,7 Z M2,7 L12,12 L22,7 M12,12 L12,22 M7,4 L17,9"),
            "chat" to listOf("M4,3 L20,3 L20,17 L9,17 L4,22 Z M8,8 L16,8 M8,12 L14,12"),
            "send" to listOf("M3,3 L22,12 L3,21 L6,12 Z M6,12 L22,12"),
            "flash" to listOf("M13,2 L4,14 L11,14 L10,22 L20,9 L13,9 Z"),
            "switch" to listOf("M4,8 L18,8 L14,4 M20,16 L6,16 L10,20"),
            "plus" to listOf("M12,4 L12,20 M4,12 L20,12"),
            "minus" to listOf("M4,12 L20,12"),
            "reset" to listOf("M3,10 A9,9 0,1 1,5,18 M3,3 L3,10 L10,10"),
            "expand" to listOf("M3,9 L3,3 L9,3 M15,3 L21,3 L21,9 M21,15 L21,21 L15,21 M9,21 L3,21 L3,15"),
            "stop" to listOf("M5,5 L19,5 L19,19 L5,19 Z"),
            "trash" to listOf("M3,6 L21,6 M8,6 L8,3 L16,3 L16,6 M5,6 L6,21 L18,21 L19,6 M10,10 L10,17 M14,10 L14,17"),
            "info" to listOf("M22,12 A10,10 0,1 1,2,12 A10,10 0,1 1,22,12 M12,11 L12,17 M12,7 L12,7.1"),
            "check" to listOf("M4,12 L9,17 L20,6")
        )
    }
}
