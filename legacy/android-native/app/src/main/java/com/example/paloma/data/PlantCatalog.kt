package com.example.paloma.data

import com.example.paloma.models.*

object PlantCatalog {
    private val safety = listOf(
        "A photograph or reference model cannot confirm that a plant is safe to consume.",
        "Verify plant identity and follow reviewed guidance before use.",
        "Medicinal instructions, doses and treatment advice are not supplied in this prototype."
    )
    private fun guide(name: String) = PreparationGuide(
        "Before preparing $name", "Leaves • sample learning guide",
        listOf("A verified plant reference", "A clear photograph", "A reviewed preparation guide (not yet supplied)"),
        listOf(
            PreparationStep(1, "Confirm the plant", "Compare the whole plant, leaves and flowers with a trusted botanical reference. Ask a qualified professional to verify its identity before considering any use."),
            PreparationStep(2, "Check the plant part", "Read the reviewed guide to confirm which plant part it describes. This sample describes leaves for observation only; it does not provide a recipe."),
            PreparationStep(3, "Read the precautions", "Check the precautions and the source of the instructions. If the identity, suitability or instructions are unclear, stop and ask a qualified professional."),
            PreparationStep(4, "Use reviewed instructions", "A pharmacist-reviewed preparation guide has not been supplied for this plant. Do not prepare or consume it based on this sample. Return when reviewed instructions are available.")
        ), safety, "PALOMA sample editorial content • not pharmacist reviewed"
    )
    val plants = listOf(
        Plant("lagundi", "Lagundi", "Vitex negundo L.", listOf("Lagundi"),
            "A shrub or small tree in the mint family. Explore its distinctive leaves and compare the reference photograph with what you observe outdoors.",
            listOf("plants/lagundi.jpg"), listOf("Compound leaves with slender, pointed leaflets", "Often five leaflets radiating from a shared point", "Leaf undersides can appear paler than the upper surface"),
            listOf("Leaves", "Flowers", "Stems"), guide("Lagundi"), safety,
            listOf(ContentSource("Kew • Plants of the World Online", "https://powo.science.kew.org/taxon/865894-1"),
                ContentSource("World Agroforestry • botanical reference", "https://apps.worldagroforestry.org/treedb/AFTPDFS/Vitex_negundo.pdf")),
            photoCredit = "Doronenko • CC BY 2.5 • Wikimedia Commons. Photograph displayed with a crop; original file unchanged."),
        Plant("sambong", "Sambong", "Blumea balsamifera (L.) DC.", listOf("Sambong"),
            "A leafy shrub in the daisy family. This sample entry invites you to observe the leaf shape, texture and arrangement without drawing conclusions about medicinal use.",
            listOf("plants/sambong.jpg"), listOf("Elongated leaves with a textured surface", "Toothed leaf margins", "Compare leaf arrangement and the whole plant with a botanical reference"),
            listOf("Leaves", "Stems"), guide("Sambong"), safety,
            listOf(ContentSource("Kew • taxonomic search", "https://powo.science.kew.org/results?q=Blumea%20balsamifera")),
            photoCredit = "Prenn • CC BY-SA 3.0 • Wikimedia Commons. Resized thumbnail displayed with a crop."),
        Plant("akapulko", "Akapulko", "Senna alata (L.) Roxb.", listOf("Akapulko"),
            "A tropical shrub known for its upright yellow flower clusters. Look closely at the paired leaflets in the reference photograph. This is a learning entry, not a medicinal recommendation.",
            listOf("plants/akapulko.png"), listOf("Large compound leaves with paired leaflets", "Broad, rounded leaflet tips", "Upright yellow flower clusters when flowering"),
            listOf("Leaves", "Flowers"), guide("Akapulko"), safety,
            listOf(ContentSource("Kew • Plants of the World Online", "https://powo.science.kew.org/taxon/urn:lsid:ipni.org:names:1192167-2")),
            photoCredit = "Lollykaps • CC BY-SA 4.0 • Wikimedia Commons. Resized thumbnail displayed with a crop.")
    )
    fun find(id: String?) = plants.find { it.id == id }
    fun search(query: String, saved: Set<String>? = null) = plants.filter {
        (saved == null || it.id in saved) &&
            (query.isBlank() || "${it.commonName} ${it.scientificName} ${it.localNames.joinToString()}".contains(query.trim(), true))
    }
}
