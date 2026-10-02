import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:isar/isar.dart';

import '../../core/app_config.dart';
import '../models/chat_message.dart';
import 'db_service.dart';

final chatMessagesProvider = StreamProvider<List<ChatMessage>>((ref) {
  return DBService.isar.chatMessages.where().sortByTimestamp().watch(
        fireImmediately: true,
      );
});

final aiServiceProvider = Provider<AIService>((ref) => AIService());

class AIService {
  Future<void> ask(String prompt) async {
    final clean = prompt.trim();
    if (clean.isEmpty) return;

    final user = ChatMessage()
      ..text = clean
      ..isUser = true
      ..timestamp = DateTime.now();
    await DBService.isar.writeTxn(() => DBService.isar.chatMessages.put(user));

    final endpoints = AppConfig.aiEndpoints;
    if (endpoints.isEmpty) {
      throw const AIServiceException(
        'المساعد غير مهيأ بعد. أضف رابط بوابة AI في إعدادات البناء.',
      );
    }

    AIServiceException? lastError;
    for (final endpoint in endpoints) {
      try {
        final reply = await _request(endpoint, clean);
        final assistant = ChatMessage()
          ..text = reply
          ..isUser = false
          ..timestamp = DateTime.now();
        await DBService.isar.writeTxn(
          () => DBService.isar.chatMessages.put(assistant),
        );
        return;
      } on AIServiceException catch (error) {
        lastError = error;
      } on TimeoutException {
        lastError = const AIServiceException('انتهت مهلة الاتصال ببوابة AI.');
      } catch (_) {
        lastError = const AIServiceException(
          'تعذر الوصول إلى بوابة AI. تحقق من اتصال الإنترنت ثم حاول مجددًا.',
        );
      }
    }

    throw lastError ??
        const AIServiceException('تعذر إكمال طلب الذكاء الاصطناعي.');
  }

  Future<String> _request(String endpoint, String prompt) async {
    final uri = Uri.tryParse(endpoint);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const AIServiceException('رابط بوابة AI غير صالح.');
    }

    final response = await http
        .post(
          uri,
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'prompt': prompt}),
        )
        .timeout(Duration(seconds: AppConfig.aiTimeoutSeconds));

    Map<String, dynamic> data = <String, dynamic>{};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      // Keep the status-specific error below; gateways should return JSON.
    }

    final reply = data['reply'];
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        reply is String &&
        reply.trim().isNotEmpty) {
      return reply.trim();
    }

    final message = data['error'];
    if (message is String && message.trim().isNotEmpty) {
      throw AIServiceException(message.trim());
    }

    throw AIServiceException('بوابة AI أعادت رمز HTTP ${response.statusCode}.');
  }

  Future<void> clearHistory() async {
    await DBService.isar.writeTxn(() => DBService.isar.chatMessages.clear());
  }
}

class AIServiceException implements Exception {
  final String message;
  const AIServiceException(this.message);

  @override
  String toString() => message;
}
