package com.example.paloma

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // One-time import from the previous native application. UI lives in Dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "paloma/legacy_migration")
            .setMethodCallHandler { call, result ->
                if (call.method != "readLegacyState") {
                    result.notImplemented()
                } else {
                    val previous = getSharedPreferences("paloma", MODE_PRIVATE)
                    result.success(mapOf(
                        "welcomed" to previous.getBoolean("welcomed", false),
                        "bookmarks" to previous.getStringSet("bookmarks", emptySet())?.toList(),
                        "speed" to previous.getFloat("speechSpeed", 1f).toDouble(),
                        "voice" to previous.getString("voice", null),
                        "history" to previous.getString("history", "[]"),
                        "photoRoot" to java.io.File(filesDir, "scans").absolutePath
                    ))
                }
            }
    }
}
