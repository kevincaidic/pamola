import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../app_state.dart';
import '../models/plant.dart';
import '../services/backend_chat_service.dart';
import '../widgets/design.dart';
import '../widgets/floating_assistant.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.app,
    required this.plantContext,
    this.initialImage,
  });
  final AppState app;
  final ChatContext plantContext;
  final XFile? initialImage;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController(), scroll = ScrollController();
  final messages = <ChatMessage>[];
  bool pending = false;
  bool attaching = false;
  Uint8List? draftImage;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialImage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_attachImage(recoveredImage: widget.initialImage));
        }
      });
    }
  }

  Future<void> _attachImage({XFile? recoveredImage}) async {
    if (pending || attaching) return;
    final token = generation;
    setState(() => attaching = true);
    try {
      if (recoveredImage == null) {
        await widget.app.store.setChatPickerContext(widget.plantContext);
      }
      final file = recoveredImage ?? await widget.app.media.pickGallery();
      if (file == null || !mounted || token != generation) return;
      final bytes = await widget.app.media.prepareImage(file);
      if (!mounted || token != generation) return;
      if (!widget.app.chat.isDemo && bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Choose an image smaller than 5 MB.');
      }
      setState(() => draftImage = bytes);
    } catch (error) {
      if (mounted && token == generation) {
        setState(() => attaching = false);
        await showMessage(
          context,
          error is FormatException
              ? error.message
              : 'Could not attach this image. Choose another photograph and try again.',
        );
      }
    } finally {
      try {
        await widget.app.store.setChatPickerContext(null);
      } catch (_) {
        debugPrint('Unable to clear the chat image picker state.');
      }
      if (mounted && token == generation) setState(() => attaching = false);
    }
  }

  static const suggestions = [
    'Can you explain this step more simply?',
    'What does this preparation term mean?',
    'Which part of the plant does this guide describe?',
    'What precautions are listed?',
  ];
  Future<void> _send({String? suggestion}) async {
    final text = (suggestion ?? input.text).trim();
    if ((text.isEmpty && draftImage == null) || pending || attaching) return;
    if (text.length > 2000) {
      await showMessage(
        context,
        'Please keep your message under 2,000 characters.',
      );
      return;
    }
    input.clear();
    setState(() {
      messages.add(ChatMessage(text, fromUser: true, imageBytes: draftImage));
      draftImage = null;
    });
    await _reply(text);
  }

  Future<void> _reply(String text) async {
    final token = ++generation;
    setState(() => pending = true);
    _bottom();
    try {
      final reply = await widget.app.chat
          .reply(text, widget.plantContext, List.unmodifiable(messages))
          .timeout(const Duration(seconds: 40));
      if (!mounted || token != generation) return;
      setState(() {
        pending = false;
        messages.add(ChatMessage(reply));
      });
    } catch (error) {
      if (!mounted || token != generation) return;
      setState(() {
        pending = false;
        messages.add(
          ChatMessage(
            error is ChatRequestException
                ? error.message
                : 'Could not get a response. Check your connection and retry.',
            failed: true,
          ),
        );
      });
    }
    _bottom();
  }

  void _bottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        unawaited(
          scroll.animateTo(
            scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    generation++;
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plant = widget.plantContext.plant, step = widget.plantContext.step;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('PAMOLA Assistant'),
        actions: [
          IconButton(
            tooltip: 'New Conversation',
            icon: const Icon(Icons.add),
            onPressed: () {
              generation++;
              input.clear();
              setState(() {
                messages.clear();
                pending = false;
                attaching = false;
                draftImage = null;
              });
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ContentWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (widget.app.chat.isDemo)
                        const PlantBadge(
                          'Demo assistant • sample replies',
                          caution: true,
                        ),
                      if (plant != null)
                        PlantBadge(
                          '${plant.name}${step == null ? ' • plant context' : ' • Step ${step.number}'}',
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (step != null && !keyboard) ...[
                      Notice('${step.title}: ${step.text}'),
                      const SizedBox(height: 16),
                    ],
                    if (messages.isEmpty) ...[
                      const Center(child: RobotAvatar(size: 100)),
                      const SizedBox(height: 12),
                      _bubble(
                        ChatMessage(
                          widget.app.chat.isDemo
                              ? "Hello, curious mind. I'm PAMOLA's demo assistant. I can explain the sample guide, plant parts and listed precautions. You can attach a photo, but image analysis and a chatbot backend are not connected."
                              : 'Ask about herbal plants in English, Filipino, or Cebuano, or attach a plant photo. Sent questions and photos are processed by Google Gemini. Photo identification may be inaccurate; verify before use.',
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Eyebrow('A place to start'),
                      const SizedBox(height: 12),
                      for (final question in suggestions)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ActionButton(
                            question,
                            secondary: true,
                            onPressed: pending || attaching
                                ? null
                                : () => _send(suggestion: question),
                          ),
                        ),
                    ],
                    for (final message in messages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          children: [
                            _bubble(message),
                            if (message.failed) ...[
                              const SizedBox(height: 8),
                              ActionButton(
                                'Retry Response',
                                icon: Icons.refresh,
                                secondary: true,
                                onPressed: pending
                                    ? null
                                    : () {
                                        final text = messages
                                            .where((m) => m.fromUser)
                                            .lastOrNull
                                            ?.text;
                                        if (text == null) return;
                                        setState(
                                          () => messages.removeWhere(
                                            (m) => m.failed,
                                          ),
                                        );
                                        unawaited(_reply(text));
                                      },
                              ),
                            ],
                          ],
                        ),
                      ),
                    if (pending)
                      const Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Flexible(child: Text('PAMOLA is typing…')),
                        ],
                      ),
                  ],
                ),
              ),
              if (draftImage != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Palette.sage,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Palette.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          draftImage!,
                          key: const ValueKey('chat-image-preview'),
                          width: 64,
                          height: 64,
                          cacheWidth: 200,
                          fit: BoxFit.cover,
                          semanticLabel: 'Selected image attachment',
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Image ready to send',
                          style: TextStyle(color: Palette.forest),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove attached image',
                        onPressed: attaching
                            ? null
                            : () => setState(() => draftImage = null),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: attaching ? 'Opening image' : 'Attach image',
                      onPressed: pending || attaching
                          ? null
                          : () => _attachImage(),
                      icon: attaching
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.attach_file),
                    ),
                    Expanded(
                      child: TextField(
                        controller: input,
                        minLines: 1,
                        maxLines: keyboard ? 3 : 5,
                        maxLength: 2000,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Ask about this plant…',
                          counterText: '',
                        ),
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Send message',
                      onPressed: pending || attaching ? null : () => _send(),
                      icon: const Icon(Icons.send_outlined),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage message) => Align(
    alignment: message.fromUser ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: EdgeInsets.only(
        left: message.fromUser ? 28 : 0,
        right: message.fromUser ? 0 : 28,
      ),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: message.fromUser
            ? Palette.green
            : message.failed
            ? Palette.amberBg
            : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: message.fromUser ? null : Border.all(color: Palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.imageBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                message.imageBytes!,
                key: const ValueKey('chat-message-image'),
                height: 180,
                width: double.infinity,
                cacheWidth: 600,
                fit: BoxFit.contain,
                semanticLabel: 'Image attached to your message',
              ),
            ),
            if (message.text.isNotEmpty) const SizedBox(height: 10),
          ],
          if (message.text.isNotEmpty)
            SelectableText(
              message.text,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: message.fromUser ? Colors.white : Palette.ink,
              ),
            ),
        ],
      ),
    ),
  );
}
