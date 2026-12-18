import '../models/plant.dart';

abstract class ChatService {
  bool get isDemo;
  Future<String> reply(
    String message,
    ChatContext context,
    List<ChatMessage> conversation,
  );
  void dispose() {}
}

class BackendConfiguration {
  // Only a public backend address belongs here. Secret keys stay on the server.
  static const baseUrl = String.fromEnvironment('PALOMA_BACKEND_URL');
}

class DemoChatService extends ChatService {
  @override
  bool get isDemo => true;
  @override
  Future<String> reply(
    String message,
    ChatContext context,
    List<ChatMessage> conversation,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final latest = conversation.where((entry) => entry.fromUser).lastOrNull;
    if (latest?.imageBytes != null) {
      return 'Your image is attached to this conversation. I am a local demo '
          'assistant and cannot analyze images or identify plants from photos yet. '
          'No image has been uploaded. '
          '${context.plant == null ? 'Choose a plant in the Library to ask about its sample guide.' : 'This chat is still about ${context.plant!.name}${context.step == null ? '' : ', Step ${context.step!.number}'}. You can ask a text question about that sample guide.'}';
    }
    final text = message.toLowerCase();
    if (text.contains('precaution') || text.contains('safe')) {
      return context.plant?.precautions.join('\n\n') ??
          'Verify identity with a qualified professional. Reviewed precautions for a specific plant are not available in this conversation.';
    }
    if (text.contains('part')) {
      final guide = context.plant?.guide;
      return guide == null
          ? 'Choose a plant in the library to see which part its guide describes.'
          : 'This sample guide describes ${guide.part.toLowerCase()}. It is for learning only; a medicinal recipe has not been supplied.';
    }
    if (text.contains('term')) {
      return 'To verify means to check against a reliable reference. A leaflet is one section of a compound leaf. This demo explains only these sample terms; further definitions require reviewed content.';
    }
    if (text.contains('step') || text.contains('simpl')) {
      final step = context.step;
      if (step == null) {
        return 'Confirm the plant, then check the plant part and precautions. No reviewed preparation recipe is available. Open a guide step to ask about that specific step.';
      }
      final simple = switch (step.number) {
        1 => 'Make sure you know exactly which plant it is.',
        2 => 'Check which part the reviewed instructions use.',
        3 => 'Read the warnings before taking any action.',
        _ => 'Wait for reviewed instructions; this sample is not a recipe.',
      };
      return 'Step ${step.number}: ${step.title}.\n\n${step.text}\n\nIn simpler terms: $simple';
    }
    return "I'm a demo assistant with a small set of sample replies. I can explain a guide step, plant parts, sample terms or listed precautions. Reviewed medical instructions and unrestricted AI answers are not available.";
  }
}
