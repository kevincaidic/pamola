# Pamola branding

`Pamola Branding.png` is the supplied original logo. The app uses a trimmed copy,
`pamola-logo.png`, on the Get Started screen. Run `tools/generate-branding.ps1`
to regenerate that copy and all Android/iOS launcher sizes from the original.
Android adaptive and themed icons use padded copies that keep the full logo
inside the safe area; opaque launcher icons use a light lavender background.
`tools/generate-ios-icons.ps1` also delegates to this generator.

## Previous welcome illustration

`welcome-herb.png` is a 1024×1536 PNG with transparency, generated using the built-in `image_gen` tool for the welcome-screen reference supplied by the user. It is decorative artwork, not a reviewed species-identification image. The logo, circle, typography, and button are rendered separately in Flutter.

Final generation prompt:

> Use case: illustration-story. Asset type: transparent botanical illustration for the PALOMA Flutter mobile welcome screen. Input image 1 is a STYLE AND SUBJECT REFERENCE ONLY: the user's welcome-screen mockup. Generate ONLY the central herbal sprig artwork, not the screen, not the logo, not the circle behind it. One upright green mint-like herbal sprig with an elegant branching slender stem, around six broad pointed serrated deeply veined leaves arranged naturally along the stem, and a slim flowering spike of tiny pale green buds at the top. Match the reference's traditional botanical engraving/watercolor illustration: natural green leaves, crisp detailed leaf venation, fine ink lines, subtle painted textures, delicate warm green stem. Portrait composition, complete sprig from stem tip to flower tip, balanced natural silhouette, largest leaves across the middle, isolated with an actual fully transparent background. The plant should fill most of the canvas with small transparent margins, approximately 2:3 width:height silhouette. No text, no logo, no app UI, no border, no background circle, no pot, no ground, no shadow. Decorative artwork, no medicinal or species identification claims.
