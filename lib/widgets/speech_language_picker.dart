import 'package:flutter/material.dart';
import '../models/speech_language.dart';
import '../services/speech_service.dart';
import 'design.dart';

Future<void> showSpeechLanguagePicker(
  BuildContext context,
  SpeechService speech,
) async {
  await speech.refreshVoices();
  if (!context.mounted) return;
  final language = await showDialog<SpeechLanguage>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Voice guide language'),
      children: [
        for (final language in SpeechLanguage.values)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, language),
            child: Row(
              children: [
                Icon(
                  speech.language == language
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: Palette.green,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(language.label),
                      Text(
                        speech.voicesFor(language).isEmpty
                            ? 'Text available · No offline voice on this device'
                            : 'Text and offline voice available',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 12, 24, 8),
          child: Text(
            'These languages apply to the sample guide. Audio needs a matching '
            'offline voice from your device’s text-to-speech engine.',
            style: TextStyle(fontSize: 12, color: Palette.muted),
          ),
        ),
      ],
    ),
  );
  if (language == null) return;
  await speech.selectLanguage(language);
  if (speech.error != null && context.mounted) {
    await showMessage(context, speech.error!);
  }
}

class SpeechLanguageControl extends StatelessWidget {
  const SpeechLanguageControl({
    super.key,
    required this.speech,
    this.compact = false,
  });
  final SpeechService speech;
  final bool compact;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: speech,
    builder: (_, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (compact)
          TextButton.icon(
            onPressed: () => showSpeechLanguagePicker(context, speech),
            icon: const Icon(Icons.translate, size: 18),
            label: Text('${speech.language.label} · Change language'),
          )
        else
          ActionButton(
            'Guide language: ${speech.language.label}',
            secondary: true,
            icon: Icons.translate,
            onPressed: () => showSpeechLanguagePicker(context, speech),
          ),
        if (speech.availableVoices.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Text(
              '${speech.language.label} audio needs a matching offline voice on this device.',
              style: const TextStyle(fontSize: 12, color: Palette.muted),
            ),
          ),
      ],
    ),
  );
}
