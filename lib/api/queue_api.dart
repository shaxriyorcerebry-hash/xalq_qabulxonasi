import 'api_client.dart';
import '../models/models.dart';

/// Navbat API — GET /kiosk/directions, POST /kiosk/tickets, GET /kiosk/tickets/{qr}.
class QueueApi {
  final _client = ApiClient.instance;

  Future<List<Direction>> getDirections() async {
    try {
      final res = await _client.dio.get('/kiosk/directions');
      if (res.statusCode == 200 && res.data is List) {
        final list = (res.data as List)
            .map((e) => Direction.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return list;
      }
      throw ApiException('Yo\'nalishlar olinmadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  Future<Ticket> createTicket({
    required Direction direction,
    required String apiLang,
    required String directionName,
  }) async {
    try {
      final res = await _client.dio.post('/kiosk/tickets', data: {
        'direction_id': direction.id,
        'language': apiLang,
      });
      if ((res.statusCode == 200 || res.statusCode == 201) && res.data is Map) {
        return Ticket.fromCreate(res.data as Map<String, dynamic>, directionName: directionName);
      }
      throw ApiException('Talon yaratilmadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  /// Mavjud talon holatini yangilaydi (qr_token/qr_url saqlanadi).
  Future<Ticket> getTicketStatus(Ticket ticket) async {
    final token = ticket.qrToken;
    if (token == null) throw const ApiException('qr_token yo\'q');
    try {
      final res = await _client.dio.get('/kiosk/tickets/$token');
      if (res.statusCode == 200 && res.data is Map) {
        return ticket.withStatus(res.data as Map<String, dynamic>);
      }
      throw ApiException('Holat olinmadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }
}
