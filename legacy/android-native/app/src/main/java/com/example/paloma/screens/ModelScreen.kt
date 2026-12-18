package com.example.paloma.screens

import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.*
import com.example.paloma.MainActivity
import com.example.paloma.widgets.*

class ModelScreen(app: MainActivity, private val plant: String, private val asset: String, private val demo: Boolean) : Screen(app) {
    override val view: View
    private val panel=ModelPanel(app,plant,asset,demo,true)
    init {
        val shell=ui.column(16); shell.addView(toolbar("3D Exploration")); shell.addView(ui.gap(12))
        shell.addView(panel.view); view=ui.scroll(shell)
    }
    override fun onShow() { panel.resume() }
    override fun onHide() { panel.pause() }
    override fun dispose() { panel.dispose() }
    override fun save() = Bundle().apply { putString("route","model"); putString("plant",plant); putString("asset",asset); putBoolean("demo",demo) }
}

class ModelPanel(private val app: MainActivity, private val plant: String, private val asset: String, private val demo: Boolean, private val fullscreen: Boolean) {
    private val ui=Ui(app)
    val view=ui.column()
    private val frame=FrameLayout(app)
    private var model: PlantModelView?=null
    private var generation=0
    private var disposed=false
    private var paused=false
    init {
        view.addView(ui.text(plant,22f,Palette.forest,true)); view.addView(ui.gap(8))
        view.addView(ui.chip(if(demo) "Demo model • generic botanical study" else "Reference model",demo)); view.addView(ui.gap(12))
        view.addView(ui.text("Drag to rotate • Pinch to zoom.",13f,Palette.muted)); view.addView(ui.gap(12))
        frame.background=ui.background(Palette.ivory,20,true); frame.clipToOutline=true
        val height = if(fullscreen) maxOf(240,app.resources.configuration.screenHeightDp-320) else 340
        view.addView(frame,LinearLayout.LayoutParams(-1,ui.dp(height)))
        view.addView(ui.gap(10))
        val controls=ui.row().apply { gravity=Gravity.CENTER }
        controls.addView(ui.iconButton("minus","Zoom out") { model?.zoom(.85f) })
        controls.addView(ui.iconButton("plus","Zoom in") { model?.zoom(1.18f) })
        controls.addView(ui.iconButton("reset","Reset View") { model?.reset() })
        if(!fullscreen) controls.addView(ui.iconButton("expand","Fullscreen mode") { app.openModel(plant,asset,demo) })
        view.addView(controls)
        view.addView(ui.text("Zoom − / +     Reset${if(!fullscreen) "     Fullscreen" else ""}",11f,Palette.muted).apply { gravity=Gravity.CENTER })
        view.addView(Switch(app).apply { text="Automatic rotation"; textSize=14f; setTextColor(Palette.ink); minimumHeight=ui.dp(48); setOnCheckedChangeListener { _,checked -> model?.autoRotate(checked) } })
        load()
    }
    private fun load() {
        val request=++generation
        model?.onPause(); model=null; frame.removeAllViews()
        val loading=ui.column(24).apply { gravity=Gravity.CENTER; addView(ProgressBar(app)); addView(ui.gap(12)); addView(ui.text("Loading model…",14f,Palette.muted).apply { gravity=Gravity.CENTER }) }
        frame.addView(loading,FrameLayout.LayoutParams(-1,-1))
        Thread({
            val result=runCatching { app.assets.open(asset).use { GlbLoader.load(it.readBytes()) } }
            app.runOnUiThread {
                if(disposed || request!=generation || app.isDestroyed) return@runOnUiThread
                result.onSuccess { meshes ->
                    val surface=PlantModelView(app,meshes,{ frame.removeView(loading) },{ error(it) }); model=surface
                    frame.addView(surface,0,FrameLayout.LayoutParams(-1,-1))
                    if(paused) surface.onPause()
                }.onFailure { error("Couldn't load this 3D asset. Retry to reload it.") }
            }
        },"paloma-model-loader").start()
    }
    private fun error(text: String) {
        model?.onPause(); model=null; frame.removeAllViews()
        val error=ui.column(20).apply { gravity=Gravity.CENTER; addView(ui.text(text,14f,Palette.muted)); addView(ui.gap(12)); addView(ui.button("Retry","reset") { load() }) }
        frame.addView(ui.scroll(error),FrameLayout.LayoutParams(-1,-1))
    }
    fun resume() { paused=false; model?.onResume() }
    fun pause() { paused=true; model?.onPause() }
    fun dispose() { disposed=true; generation++; model?.onPause(); model=null }
}
