# Photo and asset attribution

The catalog includes real reference photographs. They are never used as evidence that the classifier has identified an uploaded image. Cropping is applied by the UI for thumbnails and hero images.

| Bundled asset | Creator | Source | License | Changes |
| --- | --- | --- | --- | --- |
| `plants/lagundi.jpg` | Doronenko | [Vitex negundo leaves.jpg](https://commons.wikimedia.org/wiki/File:Vitex_negundo_leaves.jpg) | [CC BY 2.5](https://creativecommons.org/licenses/by/2.5/) (one of the creator's offered licenses) | Original file unchanged; displayed with a crop |
| `plants/sambong.jpg` | Prenn | [Blumea balsamifera (2).JPG](https://commons.wikimedia.org/wiki/File:Blumea_balsamifera_(2).JPG) | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) | Wikimedia 960px thumbnail; displayed with a crop |
| `plants/akapulko.png` | Lollykaps | [Senna alata.png](https://commons.wikimedia.org/wiki/File:Senna_alata.png) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) | Wikimedia 960px thumbnail; displayed with a crop |

The resized Sambong and Akapulko photographs remain available under their original respective CC BY-SA licenses. Their creators do not endorse PALOMA. Individual credits and source/license links are listed above.

`models/botanical-demo.glb`, its lightweight `models/botanical-preview.glb` variant, and their generation script are original procedural artwork dedicated to the public domain under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Both models are generic botanical studies, not accurate representations of catalog species. Generate the preview variant with `node tools/generate-demo-model.cjs --preview`.

The photographs are bundled under `assets/plants/`; the procedural model is under `assets/models/`.

`assets/branding/welcome-herb.png` is an AI-generated decorative botanical illustration made with the built-in image generation tool using the user's landing-screen reference. Its generation prompt is recorded in `assets/branding/README.md`. It is not a taxonomic reference photograph or a reviewed illustration of a supported species.

The Flutter UI bundles Roboto as PalomaSans under `assets/fonts/`. Roboto is licensed under Apache 2.0; the full license is included in `assets/fonts/roboto_license.txt`. Material icons are provided by Flutter. Flutter, AndroidX, and the model-viewer renderer retain their upstream licenses; dependency versions are recorded in `pubspec.lock`.
