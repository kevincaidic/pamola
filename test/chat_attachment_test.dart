import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paloma/app_state.dart';
import 'package:paloma/data/plant_catalog.dart';
import 'package:paloma/main.dart';
import 'package:paloma/models/plant.dart';
import 'package:paloma/screens/chat_screen.dart';
import 'package:paloma/services/chat_service.dart';
import 'package:paloma/services/local_store.dart';
import 'package:paloma/services/media_service.dart';
import 'package:paloma/widgets/design.dart';

class _TestMedia extends MediaService {
  _TestMedia(super.store, this.bytes);
  final Uint8List bytes;
  XFile? selected = XFile('assets/plants/lagundi.jpg');
  XFile? recovered;
  Completer<XFile?>? pendingPick;
  bool invalidImage = false;
  @override
  Future<XFile?> pickGallery() async =>
      pendingPick == null ? selected : await pendingPick!.future;
  @override
  Future<XFile?> recoverPickerImage() async => recovered;
  @override
  Future<Uint8List> prepareImage(XFile file) async {
    if (invalidImage) {
      throw const FormatException('This image could not be decoded.');
    }
    return bytes;
  }
}

class _TestChat extends ChatService {
  @override
  bool get isDemo => false;
  final requests =
      <({String text, ChatContext context, List<ChatMessage> messages})>[];
  bool failNext = false;
  @override
  Future<String> reply(
    String message,
    ChatContext context,
    List<ChatMessage> conversation,
  ) async {
    requests.add((
      text: message,
      context: context,
      messages: List.of(conversation),
    ));
    if (failNext) {
      failNext = false;
      throw StateError('Temporary failure');
    }
    return 'Test reply';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late LocalStore store;
  late _TestMedia media;
  late _TestChat chat;
  late AppState app;
  late ChatContext plantContext;
  late Uint8List image;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'welcomed': true});
    directory = await Directory.systemTemp.createTemp('pamola-chat-test-');
    store = LocalStore(await SharedPreferences.getInstance(), directory);
    image = await File('assets/plants/lagundi.jpg').readAsBytes();
    media = _TestMedia(store, image);
    chat = _TestChat();
    app = AppState(store, media: media, chat: chat);
    final plant = PlantCatalog.plants.first;
    plantContext = ChatContext(plant: plant, step: plant.guide!.steps[1]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_tts'),
          (call) async => call.method == 'getVoices' ? [] : 1,
        );
  });
  tearDown(() async {
    app.dispose();
    await Future<void>.delayed(Duration.zero);
    await directory.delete(recursive: true);
  });
  Future<void> openChat(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: palomaTheme(),
        home: ChatScreen(app: app, plantContext: plantContext),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> attach(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Attach image'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Attaches a preview and sends image plus caption with exact plant and step context',
    (tester) async {
      await openChat(tester);
      await attach(tester);
      expect(find.byKey(const ValueKey('chat-image-preview')), findsOneWidget);
      expect(chat.requests, isEmpty);
      expect(store.pendingChatPicker, isNull);
      await tester.enterText(find.byType(TextField), 'Explain this leaf');
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-image-preview')), findsNothing);
      expect(find.byKey(const ValueKey('chat-message-image')), findsOneWidget);
      final request = chat.requests.single;
      expect(request.text, 'Explain this leaf');
      expect(request.context.plant?.id, 'lagundi');
      expect(request.context.step?.number, 2);
      expect(request.messages.last.imageBytes, image);
      expect(request.messages.last.fromUser, isTrue);
      expect(app.history, isEmpty);
      expect(directory.listSync(), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'An image can be sent without a caption and reset with New Conversation',
    (tester) async {
      await openChat(tester);
      await attach(tester);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(chat.requests.single.text, isEmpty);
      expect(chat.requests.single.messages.last.imageBytes, isNotNull);
      await tester.tap(find.byTooltip('New Conversation'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-message-image')), findsNothing);
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();
      expect(chat.requests, hasLength(1));
    },
  );

  testWidgets(
    'Removing, cancelling and rejecting an attachment preserves the typed message',
    (tester) async {
      await openChat(tester);
      await tester.enterText(find.byType(TextField), 'Keep this draft');
      await attach(tester);
      await tester.tap(find.byTooltip('Remove attached image'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-image-preview')), findsNothing);
      media.selected = null;
      await attach(tester);
      expect(find.byKey(const ValueKey('chat-image-preview')), findsNothing);
      media.selected = XFile('invalid.png');
      media.invalidImage = true;
      await attach(tester);
      expect(find.text('This image could not be decoded.'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Keep this draft'), findsOneWidget);
      expect(chat.requests, isEmpty);
      expect(store.pendingChatPicker, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Retry keeps the attachment and original caption', (
    tester,
  ) async {
    chat.failNext = true;
    await openChat(tester);
    await attach(tester);
    await tester.enterText(find.byType(TextField), 'What is in this image?');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry Response'));
    await tester.tap(find.text('Retry Response'));
    await tester.pumpAndSettle();
    expect(chat.requests, hasLength(2));
    expect(chat.requests.last.text, chat.requests.first.text);
    expect(chat.requests.last.messages.single.imageBytes, image);
    expect(find.byKey(const ValueKey('chat-message-image')), findsOneWidget);
  });

  testWidgets('An old picker result cannot attach to a new conversation', (
    tester,
  ) async {
    media.pendingPick = Completer<XFile?>();
    await openChat(tester);
    await tester.tap(find.byTooltip('Attach image'));
    await tester.pump();
    await tester.tap(find.byTooltip('New Conversation'));
    media.pendingPick!.complete(XFile('assets/plants/lagundi.jpg'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-image-preview')), findsNothing);
    expect(store.pendingChatPicker, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Recovered gallery images return to chat with plant context instead of creating a scan',
    (tester) async {
      await store.setChatPickerContext(plantContext);
      media.recovered = XFile('assets/plants/lagundi.jpg');
      await tester.pumpWidget(PalomaApp(app: app));
      await tester.pumpAndSettle();
      final screen = tester.widget<ChatScreen>(find.byType(ChatScreen));
      expect(screen.plantContext.plant?.id, 'lagundi');
      expect(screen.plantContext.step?.number, 2);
      expect(find.byKey(const ValueKey('chat-image-preview')), findsOneWidget);
      expect(app.history, isEmpty);
      expect(store.pendingChatPicker, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Preview, remove and send stay available on a small phone with keyboard and larger text',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.view.viewInsets = const FakeViewPadding(bottom: 480);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openChat(tester);
      await attach(tester);
      expect(
        find.byTooltip('Remove attached image').hitTestable(),
        findsOneWidget,
      );
      expect(find.byTooltip('Send message').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'The demo acknowledges images without claiming visual analysis or changing plant context',
    () async {
      final response = await DemoChatService().reply(
        'Identify this plant',
        plantContext,
        [ChatMessage('Identify this plant', fromUser: true, imageBytes: image)],
      );
      expect(response, contains('cannot analyze images'));
      expect(response, contains('No image has been uploaded'));
      expect(response, contains('Lagundi, Step 2'));
    },
  );

  test(
    'Preparing a chat image normalizes it without creating a stored scan image',
    () async {
      final bytes = await MediaService(
        store,
      ).prepareImage(XFile('assets/plants/lagundi.jpg'));
      expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(await directory.list().toList(), isEmpty);
    },
  );
}
