package com.example.paloma.models

data class ContentSource(val title: String, val url: String)
data class PreparationStep(val number: Int, val title: String, val text: String)
data class PreparationGuide(
    val title: String, val plantPart: String, val materials: List<String>,
    val steps: List<PreparationStep>, val precautions: List<String>,
    val source: String, val isSample: Boolean = true
)
data class Plant(
    val id: String, val commonName: String, val scientificName: String,
    val localNames: List<String>, val description: String, val images: List<String>,
    val characteristics: List<String>, val parts: List<String>,
    val guide: PreparationGuide?, val precautions: List<String>,
    val sources: List<ContentSource>, val reviewDate: String? = null,
    val modelAsset: String? = null, val traditionalUses: String? = null,
    val photoCredit: String = ""
)
enum class IdentificationStatus { RECOGNIZED, UNCERTAIN, UNKNOWN, FAILURE }
data class IdentificationResult(
    val status: IdentificationStatus, val plantId: String? = null,
    val confidence: Float? = null, val isDemo: Boolean = false, val message: String = ""
)
data class ScanEntry(
    val id: String, val imagePath: String, val timestamp: Long, val result: IdentificationResult
)
data class ChatContext(val plant: Plant?, val step: PreparationStep? = null)
data class ChatMessage(val text: String, val fromUser: Boolean, val failed: Boolean = false)
