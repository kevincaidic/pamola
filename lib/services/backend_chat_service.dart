import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/plant.dart';
import 'chat_service.dart';

class ChatRequestException implements Exception {
  const ChatRequestException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BackendChatService extends ChatService {
  BackendChatService({
    String baseUrl = BackendConfiguration.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 35),
  }) : _baseUrl = baseUrl,
       _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;
  final Duration timeout;
  @override
  bool get isDemo => false;

  Uri _endpoint(bool image) {
    final uri = Uri.tryParse(_baseUrl.trim());
    final local =
        uri != null &&
        ['localhost', '127.0.0.1', '10.0.2.2', '::1'].contains(uri.host);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path != '' && uri.path != '/') ||
        (uri.scheme != 'https' &&
            !(kDebugMode && local && uri.scheme == 'http'))) {
      throw const ChatRequestException(
        'The assistant connection is not configured. Please contact the app maintainer.',
      );
    }
    return uri.replace(path: image ? '/api/chat/image' : '/api/chat');
  }

  @override
  Future<String> reply(
    String message,
    ChatContext context,
    List<ChatMessage> conversation,
  ) async {
    final current = conversation.isNotEmpty && conversation.last.fromUser
        ? conversation.last
        : null;
    final image = current?.imageBytes;
    if (image != null && image.length > 5 * 1024 * 1024) {
      throw const ChatRequestException('Choose an image smaller than 5 MB.');
    }
    if (message.length > 2000 || (message.trim().isEmpty && image == null)) {
      throw const ChatRequestException(
        'Enter a question of up to 2,000 characters or attach a plant photo.',
      );
    }
    final history = <Map<String, String>>[];
    var total = 0;
    final previous = current == null
        ? conversation
        : conversation.take(conversation.length - 1);
    for (final entry in previous.toList().reversed) {
      if (entry.failed) continue;
      final value = entry.text.trim().isEmpty && entry.imageBytes != null
          ? '[Plant photo attached in an earlier message]'
          : entry.text.trim();
      if (value.isEmpty) continue;
      if (history.length == 12 || total + value.length > 20000) break;
      history.insert(0, {
        'role': entry.fromUser ? 'user' : 'assistant',
        'text': value,
      });
      total += value.length;
    }
    final plant = context.plant;
    final step = context.step;
    final plantContext = <String, String>{
      if (plant != null) 'plantName': plant.name,
      if (plant != null) 'scientificName': plant.scientificName,
      if (step != null)
        'step': 'Step ${step.number}: ${step.title}. ${step.text}',
    };
    final endpoint = _endpoint(image != null);
    final request = image == null
        ? (http.Request('POST', endpoint)
            ..headers['Content-Type'] = 'application/json'
            ..body = jsonEncode({
              'message': message.trim(),
              'history': history,
              'context': plantContext,
            }))
        : (http.MultipartRequest('POST', endpoint)
            ..fields.addAll({
              'message': message.trim(),
              'history': jsonEncode(history),
              'context': jsonEncode(plantContext),
            })
            ..files.add(
              http.MultipartFile.fromBytes(
                'image',
                image,
                filename: 'plant.png',
                // MediaService normalizes gallery images to PNG in memory.
                contentType: http.MediaType('image', 'png'),
              ),
            ));
    try {
      final response = await (() async {
        final streamed = await _client.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(timeout);
      if (response.statusCode != 200) {
        throw ChatRequestException(switch (response.statusCode) {
          400 =>
            'The question could not be sent. Shorten it or start a new conversation.',
          413 =>
            'The attachment is too large. Choose an image smaller than 5 MB.',
          415 =>
            'This image could not be read. Choose a JPEG, PNG, or WebP photograph.',
          429 =>
            'The assistant has reached a usage limit. Please try again later.',
          504 => 'The assistant took too long. Please retry.',
          502 || 503 =>
            'The assistant is temporarily unavailable. Please retry later.',
          _ => 'Could not get a response. Please retry later.',
        });
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['reply'] is! String ||
          (decoded['reply'] as String).trim().isEmpty) {
        throw const FormatException();
      }
      return (decoded['reply'] as String).trim();
    } on ChatRequestException {
      rethrow;
    } on TimeoutException {
      throw const ChatRequestException(
        'The assistant took too long. Check your connection and retry.',
      );
    } on FormatException {
      throw const ChatRequestException(
        'The assistant returned an unreadable response. Please retry.',
      );
    } catch (_) {
      throw const ChatRequestException(
        'Could not connect to the assistant. Check your internet connection and retry.',
      );
    }
  }

  @override
  void dispose() => _client.close();
}
