import 'api_client.dart';

/// Ariza API — POST /kiosk/applications.
///
/// ⚠️ BACKEND: bu endpoint hali yozilmagan (02 - API/03 - Ariza, status 🔴).
/// Hozircha mock — endpoint tayyor bo'lganda faqat shu metod ichi ulanadi.
class ApplicationsApi {
  final _client = ApiClient.instance;

  Future<int> submit({
    required String firstName,
    required String lastName,
    String? queueNumber,
    required String question,
    String? aiSolution,
    required String apiLang,
  }) async {
    // BACKEND: haqiqiy chaqiruv (endpoint tayyor bo'lganda):
    // final res = await _client.dio.post('/kiosk/applications', data: {
    //   'first_name': firstName, 'last_name': lastName,
    //   'queue_number': queueNumber, 'question': question,
    //   'ai_solution': aiSolution, 'language': apiLang, 'device_id': 'mobile-app',
    // });
    // return (res.data as Map)['id'] as int;

    // Mock — tarmoqqa chiqmasdan muvaffaqiyatli javob.
    await Future.delayed(const Duration(milliseconds: 600));
    // ignore: unused_local_variable
    final _ = _client; // klient keyin ishlatiladi
    return DateTime.now().millisecondsSinceEpoch % 100000;
  }
}
