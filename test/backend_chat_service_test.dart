import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paloma/data/plant_catalog.dart';
import 'package:paloma/models/plant.dart';
import 'package:paloma/services/backend_chat_service.dart';

void main() {
  test(
    'text request sends context and bounded history without duplicating current message or failures',
    () async {
      final plant = PlantCatalog.find('lagundi')!;
      final client = MockClient((request) async {
        expect(request.url.toString(), 'https://paloma.example/api/chat');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['message'], 'How is it prepared?');
        final history = body['history'] as List;
        expect(history, hasLength(12));
        expect(history.last['text'], 'Prior answer 9');
        expect(jsonEncode(history), isNot(contains('failed')));
        expect(body['context']['plantName'], 'Lagundi');
        expect(body['context']['step'], contains(plant.guide!.steps[1].text));
        expect(request.headers.keys, isNot(contains('authorization')));
        return http.Response(
          jsonEncode({'reply': 'A traditional preparation explanation.'}),
          200,
        );
      });
      final service = BackendChatService(
        baseUrl: 'https://paloma.example/',
        client: client,
      );
      addTearDown(service.dispose);
      final reply = await service.reply(
        'How is it prepared?',
        ChatContext(plant: plant, step: plant.guide!.steps[1]),
        [
          for (var i = 0; i < 10; i++) ...[
            ChatMessage('Prior question $i', fromUser: true),
            ChatMessage('Prior answer $i'),
          ],
          const ChatMessage('failed', failed: true),
          const ChatMessage('How is it prepared?', fromUser: true),
        ],
      );
      expect(reply, 'A traditional preparation explanation.');
    },
  );

  test(
    'image request uses multipart with normalized PNG, question and previous context',
    () async {
      final bytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        expect(request.url.path, '/api/chat/image');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        final multipart = latin1.decode(request.bodyBytes);
        expect(multipart, contains('name="image"; filename="plant.png"'));
        expect(multipart, contains('content-type: image/png'));
        if (calls == 1) {
          expect(multipart, contains('What is in this photo?'));
          expect(multipart, contains('Lagundi'));
        }
        return http.Response('{"reply":"Identification is uncertain."}', 200);
      });
      final service = BackendChatService(
        baseUrl: 'https://paloma.example',
        client: client,
      );
      addTearDown(service.dispose);
      expect(
        await service.reply('What is in this photo?', const ChatContext(), [
          const ChatMessage('Lagundi', fromUser: true),
          ChatMessage(
            'What is in this photo?',
            fromUser: true,
            imageBytes: bytes,
          ),
        ]),
        'Identification is uncertain.',
      );
      await service.reply('', const ChatContext(), [
        ChatMessage('', fromUser: true, imageBytes: bytes),
      ]);
    },
  );

  test(
    'invalid URL, empty questions and oversized images fail before network activity',
    () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        return http.Response('{}', 200);
      });
      for (final url in [
        '',
        'http://public.example',
        'https://key@paloma.example',
        'https://paloma.example?secret=x',
      ]) {
        final service = BackendChatService(baseUrl: url, client: client);
        await expectLater(
          service.reply('plant', const ChatContext(), []),
          throwsA(isA<ChatRequestException>()),
        );
      }
      final service = BackendChatService(
        baseUrl: 'https://paloma.example',
        client: client,
      );
      await expectLater(
        service.reply(' ', const ChatContext(), []),
        throwsA(isA<ChatRequestException>()),
      );
      await expectLater(
        service.reply('', const ChatContext(), [
          ChatMessage(
            '',
            fromUser: true,
            imageBytes: Uint8List(5 * 1024 * 1024 + 1),
          ),
        ]),
        throwsA(isA<ChatRequestException>()),
      );
      expect(calls, 0);
      client.close();
    },
  );

  test(
    'HTTP errors never display raw backend or provider error text',
    () async {
      for (final status in [400, 413, 415, 429, 502, 503, 504, 500]) {
        final service = BackendChatService(
          baseUrl: 'https://paloma.example',
          client: MockClient(
            (_) async => http.Response('sensitive provider details', status),
          ),
        );
        addTearDown(service.dispose);
        await expectLater(
          service.reply('plant', const ChatContext(), []),
          throwsA(
            isA<ChatRequestException>().having(
              (e) => e.message,
              'safe message',
              isNot(contains('sensitive')),
            ),
          ),
        );
      }
    },
  );

  test(
    'offline, timeout and malformed responses produce friendly errors',
    () async {
      for (final client in [
        MockClient(
          (_) async => throw http.ClientException('private network diagnostic'),
        ),
        MockClient((_) async => throw TimeoutException('timeout')),
        MockClient((_) async => http.Response('invalid JSON', 200)),
        MockClient((_) async => http.Response('{"reply":""}', 200)),
      ]) {
        final service = BackendChatService(
          baseUrl: 'https://paloma.example',
          client: client,
        );
        addTearDown(service.dispose);
        await expectLater(
          service.reply('plant', const ChatContext(), []),
          throwsA(isA<ChatRequestException>()),
        );
      }
    },
  );

  test('client deadline bounds a stalled HTTP call', () async {
    final service = BackendChatService(
      baseUrl: 'https://paloma.example',
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response('{"reply":"late"}', 200);
      }),
    );
    addTearDown(service.dispose);
    await expectLater(
      service.reply('plant', const ChatContext(), []),
      throwsA(
        isA<ChatRequestException>().having(
          (e) => e.message,
          'timeout message',
          contains('too long'),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
}
