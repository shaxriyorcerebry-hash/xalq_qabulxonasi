import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/api/api_client.dart';
import 'package:xalq_qabulxonasi/api/queue_api.dart';
import 'package:xalq_qabulxonasi/models/models.dart';

void main() {
  const direction = Direction(
    id: 7,
    nameUz: 'Huquqiy maslahat',
    nameRu: 'Юридическая консультация',
    room: '102',
  );

  test(
    'talon requestiga passport seriya va normalizatsiya qilingan F.I.Sh qo‘shiladi',
    () async {
      Map<String, dynamic>? sentData;
      final dio = _stubDio((options) {
        sentData = (options.data as Map).cast<String, dynamic>();
      });

      final ticket = await QueueApi(dio: dio).createTicket(
        receptionPointId: 2,
        direction: direction,
        issueId: 15,
        apiLang: 'uz',
        directionName: direction.nameUz,
        passportSeries: ' aa1234567 ',
        citizenName: '  Karimov   Jamshid  ',
      );

      expect(sentData, {
        'reception_point_id': 2,
        'direction_id': 7,
        'issue_id': 15,
        'language': 'uz',
        'passport_series': 'AA1234567',
        'citizen_name': 'Karimov Jamshid',
      });
      expect(ticket.number, 'H-001');
    },
  );

  test('bo‘sh identifikatsiya maydonlari requestga kiritilmaydi', () async {
    Map<String, dynamic>? sentData;
    final dio = _stubDio((options) {
      sentData = (options.data as Map).cast<String, dynamic>();
    });

    await QueueApi(dio: dio).createTicket(
      direction: direction,
      apiLang: 'ru',
      directionName: direction.nameRu,
      passportSeries: '   ',
      citizenName: '   ',
    );

    expect(sentData, {'direction_id': 7, 'language': 'ru'});
  });

  test('120 belgidan uzun F.I.Sh serverga yuborilmaydi', () async {
    var requestCount = 0;
    final dio = _stubDio((_) => requestCount++);

    await expectLater(
      QueueApi(dio: dio).createTicket(
        direction: direction,
        apiLang: 'uz',
        directionName: direction.nameUz,
        citizenName: List.filled(121, 'A').join(),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.message, 'message', contains('120')),
      ),
    );
    expect(requestCount, 0);
  });
}

Dio _stubDio(void Function(RequestOptions options) onRequest) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.test/api',
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        onRequest(options);
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 201,
            data: {
              'ticket_number': 'H-001',
              'qr_token': 'ticket-token',
              'room_number': '102',
              'position': 1,
              'status': 'issued',
            },
          ),
        );
      },
    ),
  );
  return dio;
}
