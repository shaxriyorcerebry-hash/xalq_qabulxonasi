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
      final res = await _client.dio.post('/avatar/ask', data: {
        'session_id': sessionId,
        'message': message,
        'language': apiLang,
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
