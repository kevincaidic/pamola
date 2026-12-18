package com.example.paloma.services

import com.example.paloma.models.ChatContext
import com.example.paloma.models.ChatMessage

/** Future adapters should send reviewed context to a backend, never store secret keys here. */
interface ChatService {
    val isDemo: Boolean
    fun reply(message: String, context: ChatContext, conversation: List<ChatMessage>, callback: (Result<String>) -> Unit)
}
object BackendConfiguration {
    // Configure a public HTTPS backend URL when implementing the adapters.
    val baseUrl: String? = null
}
class DemoChatService : ChatService {
    override val isDemo = true
    override fun reply(message: String, context: ChatContext, conversation: List<ChatMessage>, callback: (Result<String>) -> Unit) {
        val text = message.lowercase()
        val response = when {
            "precaution" in text || "safe" in text -> context.plant?.precautions?.joinToString("\n\n")
                ?: "Verify identity with a qualified professional. Reviewed precautions for a specific plant are not available in this conversation."
            "part" in text -> context.plant?.guide?.let { "This sample guide describes ${it.plantPart.lowercase()}. It is for learning only; a medicinal recipe has not been supplied." }
                ?: "Choose a plant in the library to see which part its sample guide describes."
            "term" in text -> "To verify means to check against a reliable reference. A leaflet is one section of a compound leaf. This demo explains only these sample terms; further definitions require reviewed content."
            "step" in text || "simpl" in text -> context.step?.let { "Step ${it.number}: ${it.title}.\n\n${it.text}\n\nIn simpler terms: ${when(it.number) { 1 -> "Make sure you know exactly which plant it is."; 2 -> "Check which part the reviewed instructions use."; 3 -> "Read the warnings before taking any action."; else -> "Wait for reviewed instructions; this sample is not a recipe." }}" }
                ?: "Start by confirming the plant, then check the plant part and precautions. No reviewed preparation recipe is available. Open a guide step to ask about that specific step."
            else -> "I'm a demo assistant with a small set of sample replies. I can explain a guide step, plant parts, sample terms or listed precautions. Reviewed medical instructions and unrestricted AI answers are not available."
        }
        callback(Result.success(response))
    }
}
