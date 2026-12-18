package com.example.paloma

import com.example.paloma.data.PlantCatalog
import com.example.paloma.models.*
import com.example.paloma.services.*
import org.junit.Assert.*
import org.junit.Test
import java.io.File

class PrototypeServicesTest {
    @Test fun catalogSearchMatchesScientificNamesAndSavedFilter() {
        assertEquals("lagundi",PlantCatalog.search("vitex NEGUNDO").single().id)
        assertEquals("akapulko",PlantCatalog.search("senna").single().id)
        assertTrue(PlantCatalog.search("unknown species").isEmpty())
        assertEquals(listOf("sambong"),PlantCatalog.search("",setOf("sambong")).map { it.id })
    }
    @Test fun demoNeverPretendsToClassifyOrReportsConfidence() {
        val image=File.createTempFile("plant-test-",".jpg")
        try {
            val service=DemoPlantIdentificationService()
            var outcome: IdentificationResult?=null
            service.identify(image) { outcome=it.getOrThrow() }
            assertEquals(IdentificationStatus.UNKNOWN,outcome!!.status)
            assertNull(outcome!!.plantId)
            DemoScenario.entries.forEach { scenario ->
                service.scenario=scenario; service.identify(image) { outcome=it.getOrThrow() }
                assertTrue(outcome!!.isDemo); assertNull(outcome!!.confidence)
                assertTrue(outcome!!.message.contains("classifier not connected"))
            }
        } finally { image.delete() }
    }
    @Test fun missingPhotographReturnsFailure() {
        val service=DemoPlantIdentificationService()
        service.identify(File("does-not-exist.jpg")) { assertTrue(it.isFailure) }
    }
    @Test fun chatUsesExactPlantAndStepContextAndAdmitsLimits() {
        val plant=PlantCatalog.find("sambong")!!
        val step=plant.guide!!.steps[1]
        val context=ChatContext(plant,step)
        val service=DemoChatService()
        service.reply("Explain this step simply",context,emptyList()) { reply ->
            assertTrue(reply.getOrThrow().contains("Step 2")); assertTrue(reply.getOrThrow().contains(step.text))
        }
        service.reply("What precautions are listed?",context,emptyList()) { reply -> assertEquals(plant.precautions.joinToString("\n\n"),reply.getOrThrow()) }
        service.reply("Diagnose my symptoms",context,emptyList()) { reply -> assertTrue(reply.getOrThrow().contains("unrestricted AI answers are not available")) }
    }
    @Test fun sampleGuidesAreLabeledAndHaveOrderedStepsAndNoSpeciesModels() {
        PlantCatalog.plants.forEach { plant ->
            assertTrue(plant.guide!!.isSample); assertNull(plant.reviewDate); assertNull(plant.modelAsset)
            assertEquals((1..plant.guide.steps.size).toList(),plant.guide.steps.map { it.number })
            assertTrue(plant.guide.source.contains("not pharmacist reviewed"))
        }
    }
}
