package com.example.paloma.services

import android.content.Context
import com.example.paloma.models.*
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

class LocalStore(context: Context) {
    private val app = context.applicationContext
    private val prefs = app.getSharedPreferences("paloma", Context.MODE_PRIVATE)
    var welcomed: Boolean
        get() = prefs.getBoolean("welcomed", false)
        set(value) { prefs.edit().putBoolean("welcomed", value).apply() }
    var speechSpeed: Float
        get() = prefs.getFloat("speechSpeed", 1f)
        set(value) { prefs.edit().putFloat("speechSpeed", value).apply() }
    var voiceName: String?
        get() = prefs.getString("voice", null)
        set(value) { prefs.edit().putString("voice", value).apply() }
    fun bookmarks(): Set<String> = prefs.getStringSet("bookmarks", emptySet())!!.toSet()
    fun toggleBookmark(id: String): Boolean {
        val ids = bookmarks().toMutableSet()
        val saved = if (id in ids) { ids.remove(id); false } else { ids.add(id); true }
        prefs.edit().putStringSet("bookmarks", ids).apply()
        return saved
    }
    fun history(): List<ScanEntry> = runCatching {
        val array = JSONArray(prefs.getString("history", "[]"))
        (0 until array.length()).mapNotNull { i -> runCatching {
            val obj = array.getJSONObject(i)
            ScanEntry(obj.getString("id"), obj.getString("image"), obj.getLong("time"), IdentificationResult(
                IdentificationStatus.valueOf(obj.getString("status")), obj.optString("plant").takeIf { it.isNotBlank() },
                if (obj.has("confidence")) obj.getDouble("confidence").toFloat() else null,
                obj.optBoolean("demo"), obj.optString("message")
            ))
        }.getOrNull() }.sortedByDescending { it.timestamp }
    }.getOrDefault(emptyList())
    private fun save(entries: List<ScanEntry>) {
        val array = JSONArray()
        entries.forEach { entry ->
            array.put(JSONObject().put("id", entry.id).put("image", entry.imagePath).put("time", entry.timestamp)
                .put("status", entry.result.status.name).put("plant", entry.result.plantId ?: "")
                .put("demo", entry.result.isDemo).put("message", entry.result.message).apply {
                    entry.result.confidence?.let { put("confidence", it.toDouble()) }
                })
        }
        prefs.edit().putString("history", array.toString()).apply()
    }
    fun add(entry: ScanEntry) { save(history() + entry) }
    fun delete(id: String) {
        val entries = history()
        val removed = entries.filter { it.id == id }
        val kept = entries.filterNot { it.id == id }
        save(kept)
        removed.forEach { entry -> if (kept.none { it.imagePath == entry.imagePath }) deletePhoto(entry.imagePath) }
    }
    private fun deletePhoto(path: String) {
        val file = File(path)
        val root = File(app.filesDir, "scans").canonicalFile
        if (file.canonicalFile.parentFile == root) file.delete()
    }
    fun clearHistory() { history().map { it.id }.forEach(::delete) }
}
