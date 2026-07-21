import 'api_client.dart';
import '../models/models.dart';

/// AI API — POST /avatar/ask (lex.uz RAG grounded javob).
class AiApi {
  final _client = ApiClient.instance;

  Future<AiAnswer> ask({
    required String message,
    required String apiLang,
    String? sessionId,
    List<ChatMsg> history = const [],
  }) async {
    try {
      // ⚠️ Backend maydoni — `question` (ilgari `message` edi, endi 422 beradi).
      // `session_id`/`history` qo'shimcha yuboriladi (server e'tiborsiz qoldiradi,
      // xato bermaydi) — kelgusi kontekst qo'llovi uchun zarar qilmaydi.
      final res = await _client.dio.post('/avatar/ask', data: {
        'question': message,
        'language': apiLang,
        'session_id': ?sessionId,
        if (history.isNotEmpty)
          'history': history
              .map((m) => {'role': m.fromUser ? 'user' : 'assistant', 'text': m.text})
              .toList(),
      });
      if (res.statusCode == 200 && res.data is Map) {
        return AiAnswer.fromJson(res.data as Map<String, dynamic>);
      }
      throw ApiException('AI javob bermadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }
}
