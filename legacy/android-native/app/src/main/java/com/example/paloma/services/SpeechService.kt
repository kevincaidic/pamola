package com.example.paloma.services

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.speech.tts.Voice
import com.example.paloma.models.PreparationStep
import java.util.Locale

class SpeechService(context: Context, private val store: LocalStore) {
    private val main = Handler(Looper.getMainLooper())
    private var ready = false
    private var error = "Voice guides are starting. Please try again in a moment."
    var onActiveStep: ((Int?) -> Unit)? = null
    var onError: ((String) -> Unit)? = null
    private var generation = 0
    private var queue: List<PreparationStep> = emptyList()
    private var cursor = 0
    private val engine = TextToSpeech(context.applicationContext) { status ->
        if (status == TextToSpeech.SUCCESS) main.post { configure() }
        else error = "No text-to-speech engine is available. Install or enable a speech engine in Android settings."
    }
    private fun configure() {
        val result = engine.setLanguage(Locale.ENGLISH)
        ready = result != TextToSpeech.LANG_MISSING_DATA && result != TextToSpeech.LANG_NOT_SUPPORTED
        if (!ready) error = "An English voice is unavailable. Install English voice data in Android text-to-speech settings."
        val available = voices()
        if (ready && available.isEmpty()) {
            ready = false
            error = "No offline English voice is installed. Install English voice data in Android settings and reopen PALOMA."
        }
        if(available.isNotEmpty()) engine.voice = available.find { it.name == store.voiceName } ?: available.first()
        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String?) { main.post { if (id == "$generation:$cursor") onActiveStep?.invoke(queue.getOrNull(cursor)?.number) } }
            override fun onDone(id: String?) { main.post {
                if (id == "$generation:$cursor") { cursor++; if (cursor < queue.size) speakNext() else onActiveStep?.invoke(null) }
            } }
            @Deprecated("Platform compatibility")
            override fun onError(id: String?) { main.post { if (id?.startsWith("$generation:") == true) { stop(); onError?.invoke("Speech playback failed. Check your installed voice and try again.") } } }
        })
    }
    fun voices(): List<Voice> = if (ready) runCatching { engine.voices.filter { it.locale.language == "en" && !it.isNetworkConnectionRequired }.sortedBy { it.name } }.getOrDefault(emptyList()) else emptyList()
    fun selectVoice(voice: Voice) { stop(); engine.voice = voice; store.voiceName = voice.name }
    fun play(steps: List<PreparationStep>) {
        stop()
        if (!ready) { onError?.invoke(error); return }
        if (steps.isEmpty()) return
        queue = steps; cursor = 0
        engine.setSpeechRate(store.speechSpeed)
        speakNext()
    }
    private fun speakNext() {
        val step = queue[cursor]
        if (engine.speak("Step ${step.number}. ${step.title}. ${step.text}", TextToSpeech.QUEUE_FLUSH, null, "$generation:$cursor") == TextToSpeech.ERROR) {
            stop(); onError?.invoke("Unable to play this guide. Select an available English voice in Settings.")
        }
    }
    fun stop() { generation++; engine.stop(); queue = emptyList(); onActiveStep?.invoke(null) }
    fun shutdown() { stop(); engine.shutdown() }
}
