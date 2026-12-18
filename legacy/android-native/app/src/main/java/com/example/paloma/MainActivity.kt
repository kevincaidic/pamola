package com.example.paloma

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.*
import android.widget.*
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.*
import com.example.paloma.data.PlantCatalog
import com.example.paloma.models.*
import com.example.paloma.screens.*
import com.example.paloma.services.*
import com.example.paloma.widgets.*
import com.google.android.material.dialog.MaterialAlertDialogBuilder
import java.io.File

class MainActivity : AppCompatActivity() {
    lateinit var store: LocalStore; private set
    lateinit var speech: SpeechService; private set
    val identifier: PlantIdentificationService = DemoPlantIdentificationService()
    val chatService: ChatService = DemoChatService()
    val models = ModelAssetService()
    private lateinit var ui: Ui
    private lateinit var frame: FrameLayout
    private lateinit var bottom: LinearLayout
    private val tabs = arrayOfNulls<Screen>(4)
    private val overlays = mutableListOf<Screen>()
    private var active: Screen? = null
    var selectedTab = 0; private set
    private var landing: Screen? = null
    private var importing = false
    private val gallery = registerForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri != null) importImage(uri, "gallery")
    }
    private val camera = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        if (result.resultCode == RESULT_OK) {
            if (result.data?.getBooleanExtra("gallery", false) == true) openGallery()
            else result.data?.getStringExtra("image")?.let { importImage(Uri.fromFile(File(it)), "camera", true) }
        }
    }
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightStatusBars = true
        WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightNavigationBars = true
        ui = Ui(this); store = LocalStore(this); speech = SpeechService(this, store)
        speech.onError = { message(it) }
        val root = FrameLayout(this).apply { setBackgroundColor(Palette.ivory) }
        val shell = ui.column()
        frame = FrameLayout(this)
        shell.addView(frame, LinearLayout.LayoutParams(-1, 0, 1f))
        bottom = ui.row().apply { setBackgroundColor(Palette.ivory); setPadding(ui.dp(8), ui.dp(8), ui.dp(8), ui.dp(4)); elevation = ui.dp(5).toFloat() }
        shell.addView(bottom)
        root.addView(shell, FrameLayout.LayoutParams(-1, -1, Gravity.CENTER))
        root.addOnLayoutChangeListener { _,left,_,right,_,_,_,_,_ ->
            val desired = minOf(right-left-root.paddingLeft-root.paddingRight, ui.dp(760))
            if (desired > 0 && shell.layoutParams.width != desired) shell.layoutParams = FrameLayout.LayoutParams(desired, -1, Gravity.CENTER)
        }
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, insets ->
            val safe = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            val keyboard = insets.getInsets(WindowInsetsCompat.Type.ime())
            v.setPadding(safe.left,safe.top,safe.right,maxOf(safe.bottom,keyboard.bottom))
            bottom.visibility = if (overlays.isNotEmpty() || landing != null || insets.isVisible(WindowInsetsCompat.Type.ime())) View.GONE else View.VISIBLE
            insets
        }
        setContentView(root)
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                if (overlays.isNotEmpty()) back()
                else if (selectedTab != 0 && landing == null) selectTab(0)
                else { isEnabled = false; onBackPressedDispatcher.onBackPressed(); isEnabled = true }
            }
        })
        selectedTab = savedInstanceState?.getInt("tab") ?: 0
        val libraryState = savedInstanceState?.getBundle("library")
        if (libraryState != null) tabs[1] = LibraryScreen(this, libraryState.getString("query", ""), libraryState.getBoolean("saved"))
        if (!store.welcomed) {
            landing = LandingScreen(this); display(landing!!)
        } else {
            selectTab(selectedTab)
            @Suppress("DEPRECATION")
            val restored = savedInstanceState?.getParcelableArrayList<Bundle>("routes") ?: arrayListOf()
            restored.forEach { state -> restore(state)?.let { overlays.add(it) } }
            overlays.lastOrNull()?.let(::display)
        }
    }
    private fun restore(state: Bundle): Screen? = when (state.getString("route")) {
        "preview" -> state.getString("image")?.let { PreviewScreen(this, it, state.getString("source", "gallery")) }
        "result" -> state.getString("id")?.let { id -> store.history().find { it.id == id }?.let { ResultScreen(this, it) } }
        "plant" -> PlantCatalog.find(state.getString("plant"))?.let { plant ->
            val entry = store.history().find { it.id == state.getString("entry") }
            PlantDetailScreen(this, plant, entry, state.getInt("detailTab"))
        }
        "chat" -> {
            val plant = PlantCatalog.find(state.getString("plant")); val step = plant?.guide?.steps?.find { it.number == state.getInt("step") }
            ChatScreen(this, ChatContext(plant, step), state)
        }
        "model" -> ModelScreen(this, state.getString("plant", "Botanical study"), state.getString("asset", models.demoAsset), state.getBoolean("demo", true))
        else -> null
    }
    private fun tab(index: Int): Screen = tabs[index] ?: when(index) {
        0 -> HomeScreen(this); 1 -> LibraryScreen(this); 2 -> HistoryScreen(this); else -> SettingsScreen(this)
    }.also { tabs[index] = it }
    fun start(index: Int = 0) { store.welcomed = true; landing?.dispose(); landing = null; selectTab(index) }
    fun selectTab(index: Int) {
        active?.onHide(); overlays.forEach { it.dispose() }; overlays.clear()
        selectedTab = index; display(tab(index)); renderNavigation()
    }
    private fun renderNavigation() {
        bottom.removeAllViews(); bottom.visibility = if(overlays.isEmpty() && landing == null) View.VISIBLE else View.GONE
        listOf("Home" to "home", "Library" to "book", "History" to "history", "Settings" to "settings").forEachIndexed { i, (label,icon) ->
            val item = ui.column(4).apply {
                gravity = Gravity.CENTER; minimumHeight = ui.dp(64)
                background = ui.background(if (i == selectedTab) Palette.sage else Palette.ivory, 18)
                isFocusable = true; contentDescription = if(i==selectedTab) "$label, selected" else label
                setOnClickListener { selectTab(i) }
                addView(ImageView(this@MainActivity).apply { setImageDrawable(LineIcon(icon, if(i==selectedTab) Palette.forest else Palette.muted)); layoutParams = LinearLayout.LayoutParams(ui.dp(23),ui.dp(23)) })
                addView(ui.text(label, 10f, if(i==selectedTab) Palette.forest else Palette.muted, i==selectedTab).apply { gravity = Gravity.CENTER; setPadding(0,ui.dp(5),0,0) })
            }
            bottom.addView(item, LinearLayout.LayoutParams(0,-2,1f).apply { setMargins(ui.dp(3),0,ui.dp(3),0) })
        }
    }
    private fun display(screen: Screen) {
        WindowCompat.getInsetsController(window,window.decorView).hide(WindowInsetsCompat.Type.ime())
        if (active !== screen) active?.onHide()
        active = screen; frame.removeAllViews()
        (screen.view.parent as? ViewGroup)?.removeView(screen.view)
        frame.addView(screen.view,FrameLayout.LayoutParams(-1,-1)); screen.onShow()
        bottom.visibility = if(overlays.isEmpty() && landing==null) View.VISIBLE else View.GONE
    }
    fun push(screen: Screen) { active?.onHide(); overlays.add(screen); display(screen) }
    fun back() {
        if (overlays.isEmpty()) { selectTab(0); return }
        overlays.removeAt(overlays.lastIndex).dispose()
        display(overlays.lastOrNull() ?: tab(selectedTab)); renderNavigation()
    }
    fun openPlant(plant: Plant, entry: ScanEntry? = null) { push(PlantDetailScreen(this,plant,entry)) }
    fun openChat(context: ChatContext) { push(ChatScreen(this,context)) }
    fun openModel(plant: String, asset: String, demo: Boolean) { push(ModelScreen(this,plant,asset,demo)) }
    fun openResult(entry: ScanEntry) {
        val plant = if (entry.result.status == IdentificationStatus.RECOGNIZED) PlantCatalog.find(entry.result.plantId) else null
        if (plant != null) openPlant(plant,entry) else push(ResultScreen(this,entry))
    }
    fun showLibrary(saved: Boolean = false) {
        selectTab(1); (tabs[1] as LibraryScreen).setSaved(saved)
    }
    fun openCamera() { if(!importing) camera.launch(Intent(this,CameraActivity::class.java)) }
    fun openGallery() { if(!importing) gallery.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) }
    private fun importImage(uri: Uri, source: String, deleteCapture: Boolean = false) {
        if(importing) return
        importing = true
        val loading = MaterialAlertDialogBuilder(this).setTitle("Opening your photograph").setView(ProgressBar(this).apply { setPadding(ui.dp(24),ui.dp(24),ui.dp(24),ui.dp(24)) }).setCancelable(false).show()
        ImageService.import(this,uri) { result ->
            importing = false; loading.dismiss()
            if(deleteCapture && uri.path != null) {
                val file = File(uri.path!!)
                if(file.parentFile?.canonicalPath == cacheDir.canonicalPath) file.delete()
            }
            if(isDestroyed || isFinishing) return@import
            result.onSuccess { file ->
                if(overlays.lastOrNull() is PreviewScreen) overlays.removeAt(overlays.lastIndex).dispose()
                push(PreviewScreen(this,file.absolutePath,source))
            }.onFailure { message("Couldn't open this image. Please choose another photograph.") }
        }
    }
    fun bookmark(id: String): Boolean = store.toggleBookmark(id)
    fun message(text: String) { if(!isFinishing) MaterialAlertDialogBuilder(this).setMessage(text).setPositiveButton("OK",null).show() }
    fun confirm(title: String, body: String, action: () -> Unit) {
        MaterialAlertDialogBuilder(this).setTitle(title).setMessage(body).setNegativeButton("Cancel",null).setPositiveButton("Delete") { _,_ -> action() }.show()
    }
    override fun onSaveInstanceState(out: Bundle) {
        out.putInt("tab",selectedTab); tabs[1]?.let { out.putBundle("library",it.save()) }
        out.putParcelableArrayList("routes",ArrayList(overlays.map { it.save() }))
        super.onSaveInstanceState(out)
    }
    override fun onResume() { super.onResume(); if(::frame.isInitialized) active?.onShow() }
    override fun onPause() { active?.onHide(); if(::speech.isInitialized) speech.stop(); super.onPause() }
    override fun onDestroy() {
        tabs.filterNotNull().forEach { it.dispose() }
        overlays.forEach { if(it is PreviewScreen && !isFinishing) it.onHide() else it.dispose() }
        if(::speech.isInitialized) speech.shutdown()
        super.onDestroy()
    }
}
