package com.example.paloma.screens

import android.graphics.Color
import android.graphics.Typeface
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.Gravity
import android.view.View
import android.widget.*
import com.example.paloma.MainActivity
import com.example.paloma.data.PlantCatalog
import com.example.paloma.models.Plant
import com.example.paloma.widgets.*
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class LandingScreen(app: MainActivity) : Screen(app) {
    override val view: View
    init {
        val content = ui.column(24)
        content.addView(ui.brand()); content.addView(ui.gap(24))
        content.addView(ui.chip("A little curiosity. A greener world.")); content.addView(ui.gap(20))
        content.addView(ui.text("Discover the plants around you.", 36f, Palette.forest, true))
        content.addView(ui.gap(12)); content.addView(ui.text("Identify herbal plants, explore them in 3D, and follow clear preparation guides.",16f,Palette.muted))
        content.addView(ui.gap(24))
        val hero = ui.card(Palette.sage, 10)
        hero.addView(ui.image("plants/lagundi.jpg",240,"Lagundi leaves • reference photograph"))
        hero.addView(ui.text("Nature, a little better understood.",13f,Palette.forest).apply { gravity = Gravity.CENTER; setPadding(0,ui.dp(12),0,ui.dp(5)) })
        content.addView(hero); content.addView(ui.gap(20))
        val features = ui.row().apply { gravity = Gravity.TOP }
        listOf("camera" to "Plant\nIdentification", "voice" to "Voice\nGuides", "cube" to "3D\nExploration").forEach { (icon,label) ->
            features.addView(ui.column().apply {
                gravity = Gravity.CENTER
                addView(ImageView(app).apply { setImageDrawable(LineIcon(icon,Palette.green)); layoutParams = LinearLayout.LayoutParams(ui.dp(24),ui.dp(24)) })
                addView(ui.text(label,11f,Palette.muted).apply { gravity = Gravity.CENTER; setPadding(0,ui.dp(6),0,0) })
            },LinearLayout.LayoutParams(0,-2,1f))
        }
        content.addView(features); content.addView(ui.gap(24))
        content.addView(ui.button("Get Started","arrow") { app.start() }); content.addView(ui.gap(12))
        content.addView(ui.button("Explore Plant Library","book",false) { app.start(1) }); content.addView(ui.gap(16))
        content.addView(ui.text("Made for curious minds. No account needed.",12f,Palette.muted).apply { gravity = Gravity.CENTER })
        view = ui.scroll(content)
    }
}

class HomeScreen(app: MainActivity) : Screen(app) {
    override val view: View
    private val recents = ui.column()
    init {
        val content = ui.column(24)
        val heading = ui.row()
        heading.addView(ui.brand(),LinearLayout.LayoutParams(0,-2,1f)); heading.addView(ui.iconButton("chat","Open PALOMA Assistant") { app.openChat(com.example.paloma.models.ChatContext(null)) })
        content.addView(heading); content.addView(ui.gap(20))
        content.addView(ui.label("Your botanical companion")); content.addView(ui.gap(8))
        content.addView(ui.text("What plant did you find today?",32f,Palette.forest,true)); content.addView(ui.gap(20))
        val scan = ui.card(Palette.forest,20)
        val compact = app.resources.configuration.screenHeightDp < 720 || app.resources.configuration.fontScale > 1.3f
        if(!compact) { scan.addView(ui.image("plants/lagundi.jpg",145,"Discover the leaf shapes of Lagundi")); scan.addView(ui.gap(16)) }
        scan.addView(ui.text("Start with a leaf.",23f,Color.WHITE,true)); scan.addView(ui.gap(6))
        scan.addView(ui.text("Capture a plant. Let curiosity take root.",14f,Color.rgb(207,223,208))); scan.addView(ui.gap(16))
        scan.addView(ui.button("Take a Photo","camera") { app.openCamera() }); scan.addView(ui.gap(10))
        scan.addView(ui.button("Upload from Gallery","image",false) { app.openGallery() })
        content.addView(scan); content.addView(ui.gap(12))
        content.addView(ui.text("Use good lighting and keep the leaves clearly visible.",12f,Palette.muted)); content.addView(ui.gap(24))
        val featuredTitle = ui.row()
        featuredTitle.addView(ui.text("Meet the herbal plants",21f,Palette.forest,true),LinearLayout.LayoutParams(0,-2,1f))
        featuredTitle.addView(ui.iconButton("arrow","See all plants") { app.showLibrary() }); content.addView(featuredTitle)
        content.addView(ui.text("A small reference collection to explore.",13f,Palette.muted)); content.addView(ui.gap(12))
        val rail = LinearLayout(app).apply { orientation = LinearLayout.HORIZONTAL }
        PlantCatalog.plants.forEach { plant ->
            val card = ui.card(Color.WHITE,10)
            card.addView(ui.image(plant.images.firstOrNull(),128,"${plant.commonName} reference photograph")); card.addView(ui.gap(10))
            card.addView(ui.text(plant.commonName,17f,Palette.forest,true)); card.addView(ui.text(plant.scientificName,11f,Palette.muted).apply { setTypeface(typeface,Typeface.ITALIC) })
            card.isFocusable = true; card.contentDescription = "Explore ${plant.commonName}"; card.setOnClickListener { app.openPlant(plant) }
            rail.addView(card,LinearLayout.LayoutParams(ui.dp(166),-2).apply { rightMargin = ui.dp(12) })
        }
        content.addView(HorizontalScrollView(app).apply { isHorizontalScrollBarEnabled = false; addView(rail) }); content.addView(ui.gap(24))
        content.addView(ui.text("Your recent discoveries",21f,Palette.forest,true)); content.addView(ui.gap(12)); content.addView(recents)
        content.addView(ui.gap(20)); content.addView(ui.note("Grow your knowledge, thoughtfully. Identification supports learning and should be verified before use.")); content.addView(ui.gap(8))
        view = ui.scroll(content)
    }
    override fun onShow() {
        recents.removeAllViews()
        val entries = app.store.history().take(3)
        if(entries.isEmpty()) {
            recents.addView(ui.text("Your first discovery starts with a photo.",14f,Palette.muted)); recents.addView(ui.gap(6))
            recents.addView(ui.text("Scan results will appear here, including clearly labeled demo results.",12f,Palette.muted))
        } else entries.forEach { entry ->
            val row = ui.row()
            row.addView(ui.image(entry.imagePath,64,"Your plant photograph"),LinearLayout.LayoutParams(ui.dp(64),ui.dp(64)))
            val info = ui.column(12)
            info.addView(ui.text(PlantCatalog.find(entry.result.plantId)?.commonName ?: "Unidentified Plant",15f,Palette.forest,true))
            info.addView(ui.text(scanDate(entry.timestamp),12f,Palette.muted))
            if(entry.result.isDemo) info.addView(ui.text("Demo result",11f,Palette.amber))
            row.addView(info,LinearLayout.LayoutParams(0,-2,1f)); row.addView(ui.iconButton("arrow","Open scan result") { app.openResult(entry) })
            row.setOnClickListener { app.openResult(entry) }; recents.addView(row); recents.addView(ui.gap(10))
        }
    }
}

class LibraryScreen(app: MainActivity, initialQuery: String = "", initialSaved: Boolean = false) : Screen(app) {
    override val view: View
    private val list = ui.column(24)
    private var saved = initialSaved
    private val search = EditText(app)
    private val filters = ui.row()
    init {
        val shell = ui.column()
        val header = ui.column(24)
        val title = ui.row(); title.addView(ui.text("Plant Library",28f,Palette.forest,true),LinearLayout.LayoutParams(0,-2,1f))
        title.addView(ui.iconButton("camera","Scan Plant") { app.openCamera() }); header.addView(title)
        header.addView(ui.text("Get to know the green around you.",14f,Palette.muted)); header.addView(ui.gap(16))
        val searchBox = ui.row().apply { background = ui.background(Color.WHITE,16,true); setPadding(ui.dp(12),0,ui.dp(6),0) }
        searchBox.addView(ImageView(app).apply { setImageDrawable(LineIcon("search",Palette.muted)); layoutParams = LinearLayout.LayoutParams(ui.dp(22),ui.dp(22)) })
        search.apply {
            hint = "Search plants or scientific names"; textSize = 14f; setTextColor(Palette.ink); setHintTextColor(Palette.muted)
            background = null; setSingleLine(true); minimumHeight = ui.dp(54); setPadding(ui.dp(12),0,ui.dp(6),0)
            inputType = android.text.InputType.TYPE_CLASS_TEXT; imeOptions = android.view.inputmethod.EditorInfo.IME_ACTION_SEARCH
            setText(initialQuery); contentDescription = "Search plant library"
        }
        searchBox.addView(search,LinearLayout.LayoutParams(0,-2,1f)); header.addView(searchBox); header.addView(ui.gap(12)); header.addView(filters)
        shell.addView(header); shell.addView(ui.scroll(list),LinearLayout.LayoutParams(-1,0,1f)); view = shell
        search.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) { render() }
            override fun afterTextChanged(s: Editable?) {}
        })
        renderFilters(); render()
    }
    fun setSaved(value: Boolean) { saved = value; renderFilters(); render() }
    private fun renderFilters() {
        filters.removeAllViews()
        listOf("All plants" to false, "Saved plants" to true).forEach { (label,value) ->
            filters.addView(ui.button(label,if(value) "bookmark" else "leaf",saved==value) { setSaved(value) },LinearLayout.LayoutParams(0,-2,1f).apply { if(!value) rightMargin = ui.dp(8) })
        }
    }
    private fun render() {
        list.removeAllViews()
        val plants = PlantCatalog.search(search.text.toString(),if(saved) app.store.bookmarks() else null)
        if(plants.isEmpty()) {
            list.addView(ui.empty(if(saved) "bookmark" else "search",if(saved && search.text.isBlank()) "Your little plant collection" else "No plants found",
                if(saved && search.text.isBlank()) "Tap a bookmark to keep your favorites here." else "Try a common or scientific name, or explore all plants.","Explore All Plants") { search.setText(""); setSaved(false) })
        } else {
            list.addView(ui.label("${plants.size} plants • sample catalog")); list.addView(ui.gap(16))
            plants.forEach { plant -> list.addView(plantRow(app,ui,plant) { if(saved) render() }); list.addView(ui.gap(12)) }
        }
        list.addView(ui.gap(12)); list.addView(ui.note("This sample catalog is for exploration. It does not mean a classifier is connected or supports these species."))
    }
    override fun onShow() { render() }
    override fun save() = Bundle().apply { putString("query",search.text.toString()); putBoolean("saved",saved) }
}

fun plantRow(app: MainActivity, ui: Ui, plant: Plant, onBookmark: () -> Unit = {}): View {
    val card = ui.row().apply { background = ui.background(Color.WHITE,20,true); setPadding(ui.dp(10),ui.dp(10),ui.dp(4),ui.dp(10)) }
    card.addView(ui.image(plant.images.firstOrNull(),84,"${plant.commonName} reference photograph"),LinearLayout.LayoutParams(ui.dp(76),ui.dp(84)))
    val info = ui.column(12); info.addView(ui.text(plant.commonName,18f,Palette.forest,true))
    info.addView(ui.text(plant.scientificName,12f,Palette.muted).apply { setTypeface(typeface,Typeface.ITALIC) })
    card.addView(info,LinearLayout.LayoutParams(0,-2,1f))
    var bookmarked = plant.id in app.store.bookmarks()
    lateinit var bookmark: ImageButton
    bookmark = ui.iconButton(if(bookmarked) "saved" else "bookmark",if(bookmarked) "Unsave ${plant.commonName}" else "Save ${plant.commonName}") {
        bookmarked = app.bookmark(plant.id); bookmark.setImageDrawable(LineIcon(if(bookmarked) "saved" else "bookmark",Palette.green))
        bookmark.contentDescription = if(bookmarked) "Unsave ${plant.commonName}" else "Save ${plant.commonName}"; onBookmark()
    }
    card.addView(bookmark); card.isFocusable = true; card.contentDescription = "Explore ${plant.commonName}"; card.setOnClickListener { app.openPlant(plant) }
    return card
}

class HistoryScreen(app: MainActivity) : Screen(app) {
    override val view: View
    private val entries = ui.column()
    init {
        val content = ui.column(24); content.addView(ui.label("Your field notes")); content.addView(ui.gap(8))
        content.addView(ui.text("Scan History",30f,Palette.forest,true)); content.addView(ui.gap(8))
        content.addView(ui.text("A record of your botanical curiosity.",14f,Palette.muted)); content.addView(ui.gap(24)); content.addView(entries)
        view = ui.scroll(content)
    }
    override fun onShow() { render() }
    private fun render() {
        entries.removeAllViews(); val history = app.store.history()
        if(history.isEmpty()) { entries.addView(ui.empty("history","Your discoveries belong here","Take a plant photograph to begin your field notes.","Scan Plant") { app.openCamera() }); return }
        history.forEach { entry ->
            val card = ui.card(Color.WHITE,12); val row = ui.row()
            row.addView(ui.image(entry.imagePath,80,"Scanned plant photograph"),LinearLayout.LayoutParams(ui.dp(68),ui.dp(80)))
            val info = ui.column(12); info.addView(ui.text(PlantCatalog.find(entry.result.plantId)?.commonName ?: "Unidentified Plant",17f,Palette.forest,true))
            info.addView(ui.text(scanDate(entry.timestamp),11f,Palette.muted))
            info.addView(ui.text(entry.result.status.name.lowercase().replaceFirstChar { it.uppercase() },12f,Palette.muted)); row.addView(info,LinearLayout.LayoutParams(0,-2,1f))
            row.addView(ui.iconButton("trash","Delete scan") { app.confirm("Delete this scan?","The saved photograph and this history entry will be deleted from your device.") { app.store.delete(entry.id); render() } })
            card.addView(row)
            if(entry.result.isDemo) { card.addView(ui.gap(8)); card.addView(ui.chip("Demo • classifier not connected",true)) }
            card.addView(ui.gap(10)); card.addView(ui.button("Open Result","arrow",false) { app.openResult(entry) }); entries.addView(card); entries.addView(ui.gap(16))
        }
    }
}

class SettingsScreen(app: MainActivity) : Screen(app) {
    override val view: View
    private lateinit var speedLabel: TextView
    init {
        val content = ui.column(24); content.addView(ui.label("Make yourself at home")); content.addView(ui.gap(8))
        content.addView(ui.text("Settings",30f,Palette.forest,true)); content.addView(ui.gap(24)); content.addView(ui.label("Voice guides")); content.addView(ui.gap(12))
        val voiceCard = ui.card()
        voiceCard.addView(ui.text("A pace that feels right",20f,Palette.forest,true)); voiceCard.addView(ui.gap(6))
        speedLabel = ui.text("",14f,Palette.muted); voiceCard.addView(speedLabel); voiceCard.addView(ui.gap(16))
        voiceCard.addView(ui.button("Change Speech Speed","voice",false) { chooseSpeed() }); voiceCard.addView(ui.gap(10))
        voiceCard.addView(ui.button("Choose Available Voice","voice",false) {
            val voices = app.speech.voices()
            if(voices.isEmpty()) app.message("No offline English voice is available yet. Enable a text-to-speech engine and install English voice data in Android settings, then try again.")
            else MaterialAlertDialogBuilder(app).setTitle("Available English voices").setItems(voices.map { "${it.locale.displayName} • ${it.name}" }.toTypedArray()) { _,index -> app.speech.selectVoice(voices[index]); app.message("Voice selected: ${voices[index].locale.displayName}") }.setNegativeButton("Cancel",null).show()
        })
        voiceCard.addView(ui.gap(12)); voiceCard.addView(ui.text("Voice availability depends on this device. Playback uses stop and replay controls.",12f,Palette.muted)); content.addView(voiceCard); content.addView(ui.gap(24))
        content.addView(ui.label("Your collection")); content.addView(ui.gap(12))
        content.addView(ui.button("Saved Plants","bookmark",false) { app.showLibrary(true) }); content.addView(ui.gap(10))
        content.addView(ui.button("Clear Scan History","trash",false) {
            if(app.store.history().isEmpty()) app.message("Your scan history is already empty.")
            else app.confirm("Clear all scan history?","This deletes every scan entry and its stored photograph. Your bookmarks will remain saved.") { app.store.clearHistory(); app.message("Scan history cleared.") }
        }); content.addView(ui.gap(24)); content.addView(ui.label("About & privacy")); content.addView(ui.gap(12))
        content.addView(ui.button("About PALOMA","info",false) { app.message("PALOMA 1.0\nYour botanical companion.\n\nExplore a sample herbal plant catalog, voice guides and an interactive demo model. The classifier and chatbot backend are not connected. Preparation content is sample editorial text, not pharmacist reviewed.\n\nPhotography credits and source links are available in each plant's Overview and in THIRD_PARTY_NOTICES.md.") })
        content.addView(ui.gap(16)); content.addView(ui.note("Your photos, bookmarks and scan history stay on this device. This build does not upload photos or send messages to a server. The gallery picker grants access only to images you select. Clear history to delete stored scan photos. App data is excluded from cloud backup."))
        content.addView(ui.gap(20)); content.addView(ui.text("Made for learning. Rooted in care.",12f,Palette.muted).apply { gravity = Gravity.CENTER }); view = ui.scroll(content)
    }
    override fun onShow() { speedLabel.text = "Current speed: ${app.store.speechSpeed}×" }
    private fun chooseSpeed() {
        val speeds = floatArrayOf(.75f,1f,1.25f)
        MaterialAlertDialogBuilder(app).setTitle("Speech speed").setSingleChoiceItems(arrayOf("Relaxed • 0.75×","Natural • 1.0×","Brisk • 1.25×"),speeds.indexOfFirst { it == app.store.speechSpeed }) { dialog,index ->
            app.speech.stop(); app.store.speechSpeed = speeds[index]; onShow(); dialog.dismiss()
        }.setNegativeButton("Cancel",null).show()
    }
}

fun scanDate(time: Long): String = SimpleDateFormat("MMM d, yyyy • h:mm a",Locale.getDefault()).format(Date(time))
