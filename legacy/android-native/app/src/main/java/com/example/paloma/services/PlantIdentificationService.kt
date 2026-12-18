package com.example.paloma.services

import com.example.paloma.models.*
import java.io.File

/** Implement a model/backend adapter here. Confidence must originate from that classifier. */
interface PlantIdentificationService {
    val isDemo: Boolean
    fun identify(image: File, callback: (Result<IdentificationResult>) -> Unit)
}

enum class DemoScenario(val label: String) {
    UNKNOWN("Unknown plant"), RECOGNIZED("Example Lagundi result"),
    UNCERTAIN("Uncertain result"), FAILURE("Analysis error")
}

class DemoPlantIdentificationService(var scenario: DemoScenario = DemoScenario.UNKNOWN) : PlantIdentificationService {
    override val isDemo = true
    override fun identify(image: File, callback: (Result<IdentificationResult>) -> Unit) {
        if (!image.exists()) {
            callback(Result.failure(IllegalStateException("The selected photograph is no longer available.")))
            return
        }
        // Deliberately never inspect image pixels or generate an arbitrary confidence score.
        callback(Result.success(IdentificationResult(
            when (scenario) {
                DemoScenario.RECOGNIZED -> IdentificationStatus.RECOGNIZED
                DemoScenario.UNCERTAIN -> IdentificationStatus.UNCERTAIN
                DemoScenario.FAILURE -> IdentificationStatus.FAILURE
                else -> IdentificationStatus.UNKNOWN
            }, if (scenario == DemoScenario.RECOGNIZED) "lagundi" else null,
            isDemo = true, message = "Demo result — classifier not connected"
        )))
    }
}
