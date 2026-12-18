package com.example.paloma.screens

import android.os.Bundle
import android.view.View
import android.widget.LinearLayout
import com.example.paloma.MainActivity
import com.example.paloma.widgets.Ui

abstract class Screen(val app: MainActivity) {
    protected val ui = Ui(app)
    abstract val view: View
    open fun onShow() {}
    open fun onHide() {}
    open fun dispose() { onHide() }
    open fun save(): Bundle = Bundle()
    protected fun toolbar(title: String, trailing: View? = null): LinearLayout = ui.row().apply {
        addView(ui.iconButton("back", "Back") { app.back() })
        addView(ui.text(title, 18f, bold = true).apply { layoutParams = LinearLayout.LayoutParams(0, -2, 1f) })
        trailing?.let { addView(it) }
    }
}
