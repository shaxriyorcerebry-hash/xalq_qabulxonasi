import 'package:dio/dio.dart';

import 'api_client.dart';
import '../models/models.dart';

/// Navbat API — GET /kiosk/reception-points, /kiosk/directions,
/// POST /kiosk/tickets, GET /kiosk/tickets/{qr}.
class QueueApi {
  QueueApi({Dio? dio}) : _dio = dio ?? ApiClient.instance.dio;

  final _client = ApiClient.instance;
  final Dio _dio;

  /// Backend `citizen_name` uchun belgilagan maksimal uzunlik.
  static const int maxCitizenNameLength = 120;

  /// `GET /kiosk/reception-points` — «kim oldiga» (1-qadam):
  /// Prezident Xalq qabulxonasi (101) / Hokim qabuli (102).
  Future<List<ReceptionPoint>> getReceptionPoints() async {
    try {
      final res = await _dio.get('/kiosk/reception-points');
      if (res.statusCode == 200 && res.data is List) {
        return (res.data as List)
            .map((e) => ReceptionPoint.fromJson((e as Map).cast<String, dynamic>()))
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      }
      throw ApiException('Qabul manzillari olinmadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  Future<List<Direction>> getDirections() async {
    try {
      final res = await _dio.get('/kiosk/directions');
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
    int? receptionPointId,
    required Direction direction,
    int? issueId,
    required String apiLang,
    required String directionName,
    String? passportSeries,
    String? citizenName,
  }) async {
    final normalizedPassport = passportSeries?.trim().toUpperCase();
    final normalizedName = citizenName?.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalizedName != null && normalizedName.length > maxCitizenNameLength) {
      throw const ApiException(
        'F.I.Sh 120 belgidan oshmasligi kerak',
        statusCode: 422,
      );
    }

    try {
      final res = await _dio.post('/kiosk/tickets', data: {
        'reception_point_id': ?receptionPointId,
        'direction_id': direction.id,
        'issue_id': ?issueId,
        'language': apiLang,
        if (normalizedPassport != null && normalizedPassport.isNotEmpty)
          'passport_series': normalizedPassport,
        if (normalizedName != null && normalizedName.isNotEmpty)
          'citizen_name': normalizedName,
      });
      if ((res.statusCode == 200 || res.statusCode == 201) && res.data is Map) {
        return Ticket.fromCreate(res.data as Map<String, dynamic>, directionName: directionName);
      }
      throw ApiException('Talon yaratilmadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  /// `GET /monitor/queue` — jonli tablo: hozir chaqirilayotgan va kutayotgan
  /// navbatlar. Ilovadagi «Qolgan navbatlar» bo'limi shundan to'ldiriladi.
  ///
  /// Javob `{calling:[…], waiting:[…], points:[…]}`. `points[]` bo'lsa (qabul
  /// manzili bo'yicha ajratilgan yangi format) — undagi ro'yxatlar birlashtiriladi.
  Future<List<QueueEntry>> getMonitorQueue() async {
    try {
      final res = await _dio.get('/monitor/queue');
      if (res.statusCode != 200 || res.data is! Map) {
        throw ApiException('Navbat holati olinmadi', statusCode: res.statusCode);
      }
      final data = (res.data as Map).cast<String, dynamic>();
      final out = <QueueEntry>[];

      void addAll(dynamic list, {required bool calling}) {
        if (list is! List) return;
        for (final e in list) {
          if (e is Map) {
            out.add(QueueEntry.fromJson(e.cast<String, dynamic>(), calling: calling));
          }
        }
      }

      final points = data['points'];
      if (points is List && points.isNotEmpty) {
        for (final p in points) {
          if (p is! Map) continue;
          addAll(p['calling'], calling: true);
          addAll(p['waiting'], calling: false);
        }
      } else {
        addAll(data['calling'], calling: true);
        addAll(data['waiting'], calling: false);
      }
      return out;
    } catch (e) {
      throw _client.toApiException(e);
    }
  }

  /// Mavjud talon holatini yangilaydi (qr_token/qr_url saqlanadi).
  Future<Ticket> getTicketStatus(Ticket ticket) async {
    final token = ticket.qrToken;
    if (token == null) throw const ApiException('qr_token yo\'q');
    try {
      final res = await _dio.get('/kiosk/tickets/$token');
      if (res.statusCode == 200 && res.data is Map) {
        return ticket.withStatus(res.data as Map<String, dynamic>);
      }
      throw ApiException('Holat olinmadi', statusCode: res.statusCode);
    } catch (e) {
      throw _client.toApiException(e);
    }
  }
}
