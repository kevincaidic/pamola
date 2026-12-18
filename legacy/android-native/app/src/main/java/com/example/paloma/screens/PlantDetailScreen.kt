package com.example.paloma.screens

import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.*
import com.example.paloma.MainActivity
import com.example.paloma.models.*
import com.example.paloma.widgets.*
import com.google.android.material.dialog.MaterialAlertDialogBuilder

class PlantDetailScreen(app: MainActivity, private val plant: Plant, private val entry: ScanEntry? = null, initialTab: Int = 0) : Screen(app) {
    override val view: View
    private var selected = initialTab
    private val content = ui.column(24)
    private val body = ui.column()
    private val tabs = ui.row()
    private val steps = mutableMapOf<Int,LinearLayout>()
    private var model: ModelPanel? = null
    private lateinit var bookmark: ImageButton
    init {
        bookmark = ui.iconButton("bookmark","Save ${plant.commonName}") {
            app.bookmark(plant.id); updateBookmark()
        }
        content.addView(toolbar("Plant Profile",bookmark)); content.addView(ui.gap(12))
        content.addView(ui.image(plant.images.firstOrNull(),230,"${plant.commonName} catalog reference photograph")); content.addView(ui.gap(20))
        content.addView(ui.label("A closer look")); content.addView(ui.gap(6))
        content.addView(ui.text(plant.commonName,34f,Palette.forest,true))
        content.addView(ui.text(plant.scientificName,17f,Palette.muted).apply { setTypeface(typeface,Typeface.ITALIC) })
        if(plant.localNames.isNotEmpty()) { content.addView(ui.gap(8)); content.addView(ui.text("Local names: ${plant.localNames.joinToString()}",12f,Palette.muted)) }
        content.addView(ui.gap(14))
        content.addView(ui.chip(if(entry?.result?.isDemo == true) "Demo example • not identified from your photo" else if(entry != null) "Identified • verify before use" else "Sample catalog • reference plant",entry?.result?.isDemo == true))
        if(entry?.result?.isDemo == true) {
            content.addView(ui.gap(10)); content.addView(ui.note("Demo result — classifier not connected. Lagundi is an example you selected, not a prediction from this photograph.",true))
        }
        if(entry != null) {
            content.addView(ui.gap(12)); content.addView(ui.image(entry.imagePath,100,if(entry.result.isDemo) "Your photograph • not analyzed" else "Your scanned photograph"))
            content.addView(ui.text(if(entry.result.isDemo) "Your photograph • not analyzed" else "Your scanned photograph",11f,Palette.muted))
        }
        entry?.result?.confidence?.let { confidence ->
            content.addView(ui.text("${if(entry.result.isDemo) "Demo confidence" else "Classifier confidence"}: ${(confidence*100).toInt()}%",13f,Palette.green))
        }
        content.addView(ui.gap(20)); content.addView(tabs); content.addView(ui.gap(20)); content.addView(body)
        view = ui.scroll(content); renderTabs(); renderBody(); updateBookmark()
    }
    private fun updateBookmark() {
        val saved = plant.id in app.store.bookmarks(); bookmark.setImageDrawable(LineIcon(if(saved) "saved" else "bookmark",Palette.green))
        bookmark.contentDescription = if(saved) "Unsave ${plant.commonName}" else "Save ${plant.commonName}"
    }
    private fun renderTabs() {
        tabs.removeAllViews()
        listOf("Overview","Preparation","3D View").forEachIndexed { index,label ->
            tabs.addView(ui.button(label,primary=selected==index) { if(selected!=index) { app.speech.stop(); model?.dispose(); model=null; selected=index; renderTabs(); renderBody(); bindSpeech() } }.apply { textSize = 11f; setPadding(ui.dp(4),ui.dp(12),ui.dp(4),ui.dp(12)) },LinearLayout.LayoutParams(0,-2,1f).apply { if(index<2) rightMargin=ui.dp(6) })
        }
    }
    private fun section(title: String, text: String) {
        body.addView(ui.text(title,20f,Palette.forest,true)); body.addView(ui.gap(8)); body.addView(ui.text(text,15f,Palette.muted)); body.addView(ui.gap(22))
    }
    private fun renderBody() {
        body.removeAllViews(); steps.clear()
        when(selected) {
            0 -> overview()
            1 -> preparation()
            else -> modelTab()
        }
    }
    private fun overview() {
        section("Meet ${plant.commonName}",plant.description)
        body.addView(ui.text("Look for these details",20f,Palette.forest,true)); body.addView(ui.gap(12))
        plant.characteristics.forEachIndexed { i, characteristic ->
            val row=ui.row()
            row.addView(ui.chip("0${i+1}")); row.addView(ui.text(characteristic,14f,Palette.ink).apply { setPadding(ui.dp(12),0,0,0) },LinearLayout.LayoutParams(0,-2,1f))
            body.addView(row); body.addView(ui.gap(12))
        }
        body.addView(ui.gap(10)); section("Plant parts",plant.parts.joinToString(" • "))
        section("Traditional use information",plant.traditionalUses ?: "Reviewed traditional-use information has not been supplied for this sample entry. Medical benefits and treatment recommendations are not available.")
        body.addView(ui.note(plant.precautions.joinToString("\n\n"),true)); body.addView(ui.gap(20))
        body.addView(ui.button("Ask about this plant","chat") { app.openChat(ChatContext(plant)) }); body.addView(ui.gap(24))
        body.addView(ui.label("Sources & transparency")); body.addView(ui.gap(8))
        body.addView(ui.text("Taxonomy references below. Descriptions and visual cues are sample editorial content and require botanical review. Preparation text has not been pharmacist reviewed.",12f,Palette.muted)); body.addView(ui.gap(12))
        plant.sources.forEach { source ->
            body.addView(ui.button(source.title,"arrow",false) {
                runCatching { app.startActivity(Intent(Intent.ACTION_VIEW,Uri.parse(source.url))) }.onFailure { app.message("No browser is available to open this source.") }
            }); body.addView(ui.gap(8))
        }
        body.addView(ui.text(plant.reviewDate?.let { "Content reviewed: $it" } ?: "Review date: not yet reviewed",12f,Palette.muted)); body.addView(ui.gap(12))
        body.addView(ui.text(plant.photoCredit,11f,Palette.muted)); body.addView(ui.gap(8))
        val photoFile = when(plant.id) { "lagundi" -> "Vitex_negundo_leaves.jpg"; "sambong" -> "Blumea_balsamifera_(2).JPG"; else -> "Senna_alata.png" }
        body.addView(ui.button("Photo Source & License","image",false) {
            runCatching { app.startActivity(Intent(Intent.ACTION_VIEW,Uri.parse("https://commons.wikimedia.org/wiki/File:$photoFile"))) }.onFailure { app.message("No browser is available. See THIRD_PARTY_NOTICES.md for attribution and licenses.") }
        })
    }
    private fun preparation() {
        val guide = plant.guide
        if(guide == null) { body.addView(ui.empty("book","A guide is growing","Preparation instructions are not available for this plant yet.")); return }
        if(guide.isSample) { body.addView(ui.chip("Sample content • not pharmacist reviewed",true)); body.addView(ui.gap(16)) }
        body.addView(ui.text(guide.title,23f,Palette.forest,true)); body.addView(ui.gap(6)); body.addView(ui.text("Plant part: ${guide.plantPart}",13f,Palette.muted)); body.addView(ui.gap(16))
        body.addView(ui.note("Verify plant identity and follow reviewed guidance before use.",true)); body.addView(ui.gap(16))
        body.addView(ui.text("Materials & references",17f,Palette.forest,true)); body.addView(ui.gap(8))
        guide.materials.forEach { body.addView(ui.text("• $it",14f,Palette.muted)); body.addView(ui.gap(6)) }
        body.addView(ui.gap(16)); body.addView(ui.button("Listen to All Steps","voice") { app.speech.play(guide.steps) }); body.addView(ui.gap(8))
        val controls=ui.row()
        controls.addView(ui.button("Stop","stop",false) { app.speech.stop() },LinearLayout.LayoutParams(0,-2,1f).apply { rightMargin=ui.dp(8) })
        controls.addView(ui.button("Speed: ${app.store.speechSpeed}×",primary=false) {
            val speeds=floatArrayOf(.75f,1f,1.25f)
            MaterialAlertDialogBuilder(app).setTitle("Speech speed").setItems(arrayOf("Relaxed • 0.75×","Natural • 1.0×","Brisk • 1.25×")) { _,index ->
                app.speech.stop(); app.store.speechSpeed=speeds[index]; renderBody(); bindSpeech()
            }.setNegativeButton("Cancel",null).show()
        },LinearLayout.LayoutParams(0,-2,1f)); body.addView(controls); body.addView(ui.gap(24))
        guide.steps.forEach { step ->
            val card=ui.card(); steps[step.number]=card
            card.addView(ui.chip("STEP ${step.number}")); card.addView(ui.gap(12)); card.addView(ui.text(step.title,20f,Palette.forest,true)); card.addView(ui.gap(8))
            card.addView(ui.text(step.text,15f,Palette.muted)); card.addView(ui.gap(16))
            card.addView(ui.button("Listen","voice",false) { app.speech.play(listOf(step)) }); card.addView(ui.gap(8))
            card.addView(ui.button("Ask about this step","chat",false) { app.openChat(ChatContext(plant,step)) })
            body.addView(card); body.addView(ui.gap(16))
        }
        body.addView(ui.note(guide.precautions.joinToString("\n\n"),true)); body.addView(ui.gap(16)); body.addView(ui.text("Content source: ${guide.source}",12f,Palette.muted))
    }
    private fun bindSpeech() {
        if(selected==1) app.speech.onActiveStep = { number -> steps.forEach { (step,card) -> card.background=ui.background(if(step==number) Palette.sage else Color.WHITE,24,true); card.contentDescription=if(step==number) "Step $step, speaking" else "Step $step" } }
    }
    private fun modelTab() {
        val asset=app.models.referenceFor(plant)
        if(asset==null) {
            body.addView(ui.note("3D model is not yet available for this plant.")); body.addView(ui.gap(16))
        }
        model=ModelPanel(app,plant.commonName,asset ?: app.models.demoAsset,asset==null,false)
        body.addView(model!!.view); body.addView(ui.gap(16))
        body.addView(ui.text("The viewer displays a bundled reference asset. It does not reconstruct a new 3D plant from your photograph. The demo model is a generic botanical study and must not be used to identify a species.",12f,Palette.muted))
    }
    override fun onShow() { updateBookmark(); bindSpeech(); model?.resume() }
    override fun onHide() { app.speech.stop(); app.speech.onActiveStep=null; model?.pause() }
    override fun dispose() { super.dispose(); model?.dispose() }
    override fun save() = Bundle().apply { putString("route","plant"); putString("plant",plant.id); putString("entry",entry?.id); putInt("detailTab",selected) }
}
