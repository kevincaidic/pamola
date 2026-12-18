import '../models/plant.dart';

class PlantCatalog {
  static const precautions = [
    'A photograph or reference model cannot confirm that a plant is safe to consume.',
    'Verify plant identity and follow reviewed guidance before use.',
    'Medicinal instructions, doses and treatment advice are not supplied in this prototype.',
  ];
  static const steps = [
    PreparationStep(
      1,
      'Confirm the plant',
      'Compare the whole plant, leaves and flowers with a trusted botanical reference. Ask a qualified professional to verify its identity before considering any use.',
      translations: {
        'fil': PreparationText(
          'Tiyakin ang pagkakakilanlan ng halaman',
          'Ihambing ang buong halaman, mga dahon at mga bulaklak sa isang mapagkakatiwalaang sanggunian tungkol sa mga halaman. Ipakumpirma ang pagkakakilanlan nito sa isang kwalipikadong propesyonal bago isaalang-alang ang anumang paggamit.',
        ),
        'ceb': PreparationText(
          'Siguroha ang pagkaila sa tanom',
          'Itandi ang tibuok tanom, mga dahon ug mga bulak sa kasaligan nga reperensiya bahin sa mga tanom. Ipakumpirma ang pagkaila niini sa usa ka kwalipikadong propesyonal sa dili pa maghunahuna sa bisan unsang paggamit.',
        ),
      },
    ),
    PreparationStep(
      2,
      'Check the plant part',
      'Read the reviewed guide to confirm which plant part it describes. This sample describes leaves for observation only; it does not provide a recipe.',
      translations: {
        'fil': PreparationText(
          'Suriin ang bahagi ng halaman',
          'Basahin ang nasuring gabay upang matiyak kung aling bahagi ng halaman ang tinutukoy nito. Ang halimbawang ito ay tungkol sa mga dahon para sa pagmamasid lamang; wala itong ibinibigay na paraan ng paghahanda.',
        ),
        'ceb': PreparationText(
          'Susihon ang bahin sa tanom',
          'Basaha ang nasusi nga giya aron masiguro kung unsang bahin sa tanom ang gihisgotan niini. Kini nga pananglitan naghisgot sa mga dahon alang lamang sa pag-obserbar; wala kini maghatag og pamaagi sa pag-andam.',
        ),
      },
    ),
    PreparationStep(
      3,
      'Read the precautions',
      'Check the precautions and the source of the instructions. If the identity, suitability or instructions are unclear, stop and ask a qualified professional.',
      translations: {
        'fil': PreparationText(
          'Basahin ang mga pag-iingat',
          'Suriin ang mga pag-iingat at ang pinagmulan ng mga tagubilin. Kung hindi malinaw ang pagkakakilanlan ng halaman, kung angkop ito, o ang mga tagubilin, huminto at magtanong sa isang kwalipikadong propesyonal.',
        ),
        'ceb': PreparationText(
          'Basaha ang mga pahimangno',
          'Susihon ang mga pahimangno ug ang tinubdan sa mga instruksyon. Kung dili klaro ang pagkaila sa tanom, kung angay ba kini gamiton, o ang mga instruksyon, hunong ug pangutana sa usa ka kwalipikadong propesyonal.',
        ),
      },
    ),
    PreparationStep(
      4,
      'Use reviewed instructions',
      'A pharmacist-reviewed preparation guide has not been supplied for this plant. Do not prepare or consume it based on this sample. Return when reviewed instructions are available.',
      translations: {
        'fil': PreparationText(
          'Gumamit ng mga nasuring tagubilin',
          'Wala pang ibinigay na gabay sa paghahanda para sa halamang ito na nasuri ng isang parmasyutiko. Huwag itong ihanda o kainin batay sa halimbawang ito. Bumalik kapag mayroon nang mga nasuring tagubilin.',
        ),
        'ceb': PreparationText(
          'Gamita ang nasusi nga mga instruksyon',
          'Wala pay gihatag nga giya sa pag-andam alang niini nga tanom nga nasusi sa usa ka parmasyutiko. Ayaw kini andama o kan-a base niini nga pananglitan. Balik kung aduna nay nasusi nga mga instruksyon.',
        ),
      },
    ),
  ];
  static PreparationGuide _guide(String name) => PreparationGuide(
    title: 'Before preparing $name',
    part: 'Leaves • sample learning guide',
    materials: const [
      'A verified plant reference',
      'A clear photograph',
      'A reviewed preparation guide (not yet supplied)',
    ],
    steps: steps,
    precautions: precautions,
    source: 'PAMOLA sample editorial content • not pharmacist reviewed',
  );
  static final plants = [
    Plant(
      id: 'lagundi',
      name: 'Lagundi',
      scientificName: 'Vitex negundo L.',
      localNames: const ['Lagundi'],
      description:
          'A leafy shrub with five-part leaves and small purple flowers. Explore the whole plant and compare its features with a trusted botanical reference.',
      images: const ['assets/plants/lagundi.jpg'],
      characteristics: const [
        'Compound leaves with slender, pointed leaflets',
        'Often five leaflets radiating from a shared point',
        'Leaf undersides can appear paler than the upper surface',
      ],
      parts: const ['Leaves', 'Flowers', 'Stems'],
      guide: _guide('Lagundi'),
      precautions: precautions,
      sources: const [
        ContentSource(
          'Kew • Plants of the World Online',
          'https://powo.science.kew.org/taxon/865894-1',
        ),
        ContentSource(
          'World Agroforestry • botanical reference',
          'https://apps.worldagroforestry.org/treedb/AFTPDFS/Vitex_negundo.pdf',
        ),
      ],
      photoCredit:
          'Doronenko • CC BY 2.5 • Wikimedia Commons. Original file unchanged; displayed with a crop.',
    ),
    Plant(
      id: 'sambong',
      name: 'Sambong',
      scientificName: 'Blumea balsamifera (L.) DC.',
      localNames: const ['Sambong'],
      description:
          'A leafy shrub in the daisy family. This sample entry invites you to observe the leaf shape, texture and arrangement without drawing conclusions about medicinal use.',
      images: const ['assets/plants/sambong.jpg'],
      characteristics: const [
        'Elongated leaves with a textured surface',
        'Toothed leaf margins',
        'Compare leaf arrangement and the whole plant with a botanical reference',
      ],
      parts: const ['Leaves', 'Stems'],
      guide: _guide('Sambong'),
      precautions: precautions,
      sources: const [
        ContentSource(
          'Kew • taxonomic search',
          'https://powo.science.kew.org/results?q=Blumea%20balsamifera',
        ),
      ],
      photoCredit:
          'Prenn • CC BY-SA 3.0 • Wikimedia Commons. Resized thumbnail displayed with a crop.',
    ),
    Plant(
      id: 'akapulko',
      name: 'Akapulko',
      scientificName: 'Senna alata (L.) Roxb.',
      localNames: const ['Akapulko'],
      description:
          'A tropical shrub known for its upright yellow flower clusters. Look closely at the paired leaflets in the reference photograph. This is a learning entry, not a medicinal recommendation.',
      images: const ['assets/plants/akapulko.png'],
      characteristics: const [
        'Large compound leaves with paired leaflets',
        'Broad, rounded leaflet tips',
        'Upright yellow flower clusters when flowering',
      ],
      parts: const ['Leaves', 'Flowers'],
      guide: _guide('Akapulko'),
      precautions: precautions,
      sources: const [
        ContentSource(
          'Kew • Plants of the World Online',
          'https://powo.science.kew.org/taxon/urn:lsid:ipni.org:names:1192167-2',
        ),
      ],
      photoCredit:
          'Lollykaps • CC BY-SA 4.0 • Wikimedia Commons. Resized thumbnail displayed with a crop.',
    ),
  ];
  static Plant? find(String? id) {
    for (final plant in plants) {
      if (plant.id == id) return plant;
    }
    return null;
  }

  static List<Plant> search(String query, {Set<String>? saved}) => plants.where(
    (plant) {
      final searchable =
          '${plant.name} ${plant.scientificName} ${plant.localNames.join(' ')}'
              .toLowerCase();
      return (saved == null || saved.contains(plant.id)) &&
          searchable.contains(query.trim().toLowerCase());
    },
  ).toList();
}
