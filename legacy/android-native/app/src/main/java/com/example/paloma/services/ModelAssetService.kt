package com.example.paloma.services

import com.example.paloma.models.Plant

class ModelAssetService {
    fun referenceFor(plant: Plant): String? = plant.modelAsset
    val demoAsset = "models/botanical-demo.glb"
}
