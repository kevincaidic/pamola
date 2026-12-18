package com.example.paloma.screens

import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.widget.*
import com.example.paloma.MainActivity
import com.example.paloma.models.*
import com.example.paloma.services.*
import com.example.paloma.widgets.Palette
import java.io.File
import java.util.UUID

class PreviewScreen(app: MainActivity, val imagePath: String, val source: String) : Screen(app) {
    override val view: View
    private val content = ui.column(24)
    private val handler = Handler(Looper.getMainLooper())
    private var analyzing = false
    private var generation = 0
    private var scenario = DemoScenario.UNKNOWN
    init { view = ui.scroll(content); render() }
    private fun render() {
        content.removeAllViews(); content.addView(toolbar(if(analyzing) "Identification" else "Photo Preview")); content.addView(ui.gap(16))
        content.addView(ui.image(imagePath,if(analyzing) 200 else 300,"Selected plant photograph").apply { scaleType = ImageView.ScaleType.FIT_CENTER })
        content.addView(ui.gap(24))
        if(analyzing) {
            content.addView(ProgressBar(app).apply { layoutParams = LinearLayout.LayoutParams(-1,ui.dp(48)) }); content.addView(ui.gap(16))
            content.addView(ui.text(if(app.identifier.isDemo) "Preparing a demo result…" else "Analyzing your plant…",25f,Palette.forest,true))
            content.addView(ui.gap(8)); content.addView(ui.text(if(app.identifier.isDemo) "Demonstrating the identification flow. No visual analysis is performed." else "Checking visual features.",14f,Palette.muted))
            if(app.identifier.isDemo) { content.addView(ui.gap(20)); content.addView(ui.note("Demo result — classifier not connected",true)) }
            return
        }
        content.addView(ui.label("One photo. A new discovery.")); content.addView(ui.gap(8))
        content.addView(ui.text("Ready to identify?",29f,Palette.forest,true)); content.addView(ui.gap(10))
        content.addView(ui.text("Check that the leaves are sharp, well lit and clearly visible. You can replace the photo before continuing.",15f,Palette.muted)); content.addView(ui.gap(20))
        if(app.identifier.isDemo) {
            content.addView(ui.note("Demo mode • classifier not connected. Your photograph will not be analyzed or assigned a real plant prediction.",true)); content.addView(ui.gap(16))
            content.addView(ui.text("Preview a demo outcome",13f,Palette.forest,true))
            val picker = Spinner(app).apply {
                minimumHeight = ui.dp(52)
                adapter = ArrayAdapter(app,android.R.layout.simple_spinner_dropdown_item,DemoScenario.entries.map { it.label })
                setSelection(DemoScenario.entries.indexOf(scenario))
                contentDescription = "Choose demonstration identification outcome"
                onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
                    override fun onItemSelected(parent: AdapterView<*>?, v: View?, position: Int, id: Long) { scenario = DemoScenario.entries[position] }
                    override fun onNothingSelected(parent: AdapterView<*>?) {}
                }
            }
            content.addView(picker); content.addView(ui.gap(12))
        }
        content.addView(ui.button("Identify Plant","leaf") { identify() }); content.addView(ui.gap(12))
        content.addView(ui.button(if(source=="camera") "Retake Photo" else "Choose Another Image",if(source=="camera") "camera" else "image",false) { if(source=="camera") app.openCamera() else app.openGallery() })
    }
    private fun identify() {
        if(analyzing) return
        analyzing = true; generation++; val request = generation; render()
        (app.identifier as? DemoPlantIdentificationService)?.scenario = scenario
        val task = Runnable {
            app.identifier.identify(File(imagePath)) { result ->
                handler.post {
                    if(request != generation || !analyzing || app.isDestroyed) return@post
                    analyzing = false
                    val outcome = result.getOrElse { IdentificationResult(IdentificationStatus.FAILURE,isDemo=app.identifier.isDemo,message="Couldn't access this photograph. Choose another image and try again.") }
                    val entry = ScanEntry(UUID.randomUUID().toString(),imagePath,System.currentTimeMillis(),outcome)
                    app.store.add(entry); render(); app.openResult(entry)
                }
            }
        }
        if(app.identifier.isDemo) handler.postDelayed(task,850) else handler.post(task)
    }
    override fun onHide() {
        generation++; handler.removeCallbacksAndMessages(null)
        if(analyzing) { analyzing = false; render() }
    }
    override fun dispose() {
        super.dispose()
        if(app.isChangingConfigurations) return
        // Delete abandoned previews, but preserve any photograph referenced by scan history.
        if(app.store.history().none { it.imagePath == imagePath }) {
            val file=File(imagePath); if(file.canonicalFile.parentFile == File(app.filesDir,"scans").canonicalFile) file.delete()
        }
    }
    override fun save() = Bundle().apply { putString("route","preview"); putString("image",imagePath); putString("source",source) }
}

class ResultScreen(app: MainActivity, private val entry: ScanEntry) : Screen(app) {
    override val view: View
    init {
        val failed = entry.result.status == IdentificationStatus.FAILURE
        val content = ui.column(24); content.addView(toolbar("Scan Result")); content.addView(ui.gap(16))
        content.addView(ui.image(entry.imagePath,240,"Your selected photograph")); content.addView(ui.gap(24))
        if(entry.result.isDemo) { content.addView(ui.chip("Demo result — classifier not connected",true)); content.addView(ui.gap(16)) }
        content.addView(ui.text(if(failed) "Something interrupted the scan." else "We couldn't confidently identify this plant.",27f,Palette.forest,true)); content.addView(ui.gap(12))
        content.addView(ui.text(if(entry.result.isDemo) {
            if(failed) "This is a demonstration of the analysis error state. The classifier is not connected and your photograph has not been analyzed."
            else "This is a ${entry.result.status.name.lowercase()} demo outcome. Your photo has not been analyzed. Explore reference plants or try another image."
        } else entry.result.message.ifBlank { "Try a clear photograph of the leaves and the whole plant. It may be outside the classifier's supported catalog." },15f,Palette.muted))
        content.addView(ui.gap(24))
        if(failed) { content.addView(ui.button("Retry Identification","reset") { app.push(PreviewScreen(app,entry.imagePath,"gallery")) }); content.addView(ui.gap(12)) }
        content.addView(ui.button("Retake Photo","camera") { app.openCamera() }); content.addView(ui.gap(12))
        content.addView(ui.button("Choose Another Image","image",false) { app.openGallery() }); content.addView(ui.gap(12))
        content.addView(ui.button("Browse Plant Library","book",false) { app.showLibrary() }); content.addView(ui.gap(24))
        content.addView(ui.note("Never consume a plant based on a photograph alone. Verify its identity and use reviewed guidance."))
        view = ui.scroll(content)
    }
    override fun save() = Bundle().apply { putString("route","result"); putString("id",entry.id) }
}
