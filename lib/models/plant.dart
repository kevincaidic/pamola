import 'dart:typed_data';

enum IdentificationStatus { recognized, uncertain, unknown, failure }

enum DemoScenario { unknown, recognized, uncertain, failure }

class ContentSource {
  const ContentSource(this.title, this.url);
  final String title;
  final String url;
}

class PreparationStep {
  const PreparationStep(
    this.number,
    this.title,
    this.text, {
    this.translations = const {},
  });
  final int number;
  final String title;
  final String text;
  final Map<String, PreparationText> translations;
  String get narration => 'Step $number. $title. $text';

  PreparationText? textFor(String language) =>
      language == 'en' ? PreparationText(title, text) : translations[language];

  String? narrationFor(String language) {
    final content = textFor(language);
    if (content == null) return null;
    final prefix = switch (language) {
      'fil' => 'Hakbang',
      'ceb' => 'Lakang',
      _ => 'Step',
    };
    return '$prefix $number. ${content.title}. ${content.text}';
  }
}

class PreparationText {
  const PreparationText(this.title, this.text);
  final String title, text;
}

class PreparationGuide {
  const PreparationGuide({
    required this.title,
    required this.part,
    required this.materials,
    required this.steps,
    required this.precautions,
    required this.source,
    this.isSample = true,
  });
  final String title, part, source;
  final List<String> materials, precautions;
  final List<PreparationStep> steps;
  final bool isSample;
}

class Plant {
  const Plant({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.description,
    required this.images,
    required this.characteristics,
    required this.parts,
    required this.precautions,
    required this.sources,
    required this.photoCredit,
    this.localNames = const [],
    this.guide,
    this.reviewDate,
    this.modelAsset,
    this.traditionalUses,
  });
  final String id, name, scientificName, description, photoCredit;
  final List<String> localNames, images, characteristics, parts, precautions;
  final List<ContentSource> sources;
  final PreparationGuide? guide;
  final String? reviewDate, modelAsset, traditionalUses;
}

class IdentificationResult {
  const IdentificationResult({
    required this.status,
    this.plantId,
    this.confidence,
    this.isDemo = false,
    this.message = '',
  });
  final IdentificationStatus status;
  final String? plantId;
  final double? confidence;
  final bool isDemo;
  final String message;
  Map<String, Object?> toJson() => {
    'status': status.name,
    'plantId': plantId,
    'confidence': confidence,
    'isDemo': isDemo,
    'message': message,
  };
  factory IdentificationResult.fromJson(Map<String, dynamic> json) =>
      IdentificationResult(
        status: IdentificationStatus.values.byName(json['status'] as String),
        plantId: json['plantId'] as String?,
        confidence: (json['confidence'] as num?)?.toDouble(),
        isDemo: json['isDemo'] == true,
        message: json['message'] as String? ?? '',
      );
}

class ScanEntry {
  const ScanEntry({
    required this.id,
    required this.imageName,
    required this.createdAt,
    required this.result,
  });
  final String id, imageName;
  final DateTime createdAt;
  final IdentificationResult result;
  Map<String, Object?> toJson() => {
    'id': id,
    'imageName': imageName,
    'createdAt': createdAt.toIso8601String(),
    'result': result.toJson(),
  };
  factory ScanEntry.fromJson(Map<String, dynamic> json) => ScanEntry(
    id: json['id'] as String,
    imageName: json['imageName'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    result: IdentificationResult.fromJson(
      json['result'] as Map<String, dynamic>,
    ),
  );
}

class ChatContext {
  const ChatContext({this.plant, this.step});
  final Plant? plant;
  final PreparationStep? step;
}

class ChatMessage {
  const ChatMessage(
    this.text, {
    this.fromUser = false,
    this.failed = false,
    this.imageBytes,
  });
  final String text;
  final bool fromUser, failed;
  final Uint8List? imageBytes;
}
