import 'api_client.dart';
import '../models/models.dart';

/// Ovozli suhbat API — `POST /avatar/voice-token`.
///
/// Real Gemini kaliti hech qachon ilovaga tushmaydi: backend qisqa muddatli
/// (≈30 daq, bir martalik) ephemeral token beradi, ilova o'sha token bilan
/// Gemini Live'ga to'g'ridan-to'g'ri WebSocket ochadi.
class VoiceApi {
  final _client = ApiClient.instance;

  /// Gemini Live'ning yaroqli oldindan tayyor ovozlari (biri tanlanadi).
  /// Boshqalar: Charon, Puck, Kore, Fenrir, Leda, Zephyr, Orus.
  static const String defaultVoice = 'Aoede';

  /// Ephemeral token oladi.
  ///
  /// ⚠️ [voice] ni **majburan yuboramiz**: server default'i `"auto"` bo'lsa,
  /// u ephemeral token konfiguratsiyasiga qulflanadi va Gemini har ulanishni
  /// `1007 — No matching speaker voice found for name: auto` bilan yopadi.
  /// Body'da yaroqli ovoz yuborilsa (`{"voice": "Aoede"}`) — token o'sha
  /// ovoz bilan chiqadi va ovozli suhbat ishlaydi. (`voice-token` body
  /// override'ni qabul qiladi — API shartnomasi 02/06.)
  Future<VoiceToken> fetchToken({String voice = defaultVoice}) async {
    try {
      final res = await _client.dio.post(
        '/avatar/voice-token',
        data: {'voice': voice},
      );
      if (res.statusCode == 200 && res.data is Map) {
        final tok = VoiceToken.fromJson((res.data as Map).cast<String, dynamic>());
        if (tok.token.isEmpty) {
          throw const ApiException('Ovoz tokeni bo\'sh keldi');
        }
        return tok;
      }
      throw ApiException('Ovoz tokeni olinmadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }
}
