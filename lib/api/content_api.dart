import 'api_client.dart';

/// Ma'lumot bo'limlari kontenti — `GET /kiosk/info/{section}`.
///
/// Bu bo'limlar **ochiq** (token talab qilinmaydi) va admin panelda
/// tahrirlanadi: ilova ularni serverdan oladi, shuning uchun matn o'zgarsa
/// yangi build chiqarish shart emas.
///
/// Javob shakli har bo'limda bir xil:
/// ```json
/// {"section": "faq", "version": 1, "updated_at": "…", "data": { … }}
/// ```
/// `data: null` bo'lishi mumkin — bu «kontent hali kiritilmagan» degani,
/// xato emas. Shu holatda ekran «ma'lumot yo'q» ko'rinishini ko'rsatadi.
class ContentApi {
  final _client = ApiClient.instance;

  /// Bo'lim kalitlari — [fetch] ga shu qiymatlar beriladi.
  static const String sections = 'sections';
  static const String config = 'config';
  static const String reception = 'reception';
  static const String receptionSchedule = 'reception-schedule';
  static const String faq = 'faq';
  static const String mobileSchedule = 'mobile-schedule';
  static const String services = 'services';
  static const String topics = 'topics';

  /// Barcha bo'limlar — birinchi yuklashda ketma-ket olinadi.
  static const List<String> all = [
    sections,
    config,
    reception,
    receptionSchedule,
    faq,
    mobileSchedule,
    services,
  ];

  /// Bitta bo'limni oladi. `?lang=all` — uchala til bir so'rovda keladi,
  /// shuning uchun til almashtirilganda tarmoqqa chiqilmaydi.
  ///
  /// Qaytadi: `data` obyekti, yoki `null` (kontent kiritilmagan / bo'lim yo'q).
  /// Tarmoq xatosida [ApiException] otadi — chaqiruvchi keshga tushadi.
  Future<Map<String, dynamic>?> fetch(String section) async {
    try {
      final res = await _client.dio.get('/kiosk/info/$section', queryParameters: {'lang': 'all'});
      if (res.statusCode == 404) return null;
      if (res.statusCode != 200 || res.data is! Map) {
        throw ApiException('${res.data}', statusCode: res.statusCode);
      }
      final data = (res.data as Map)['data'];
      return data is Map ? data.cast<String, dynamic>() : null;
    } catch (e) {
      final api = _client.toApiException(e);
      if (api.isNotFound) return null;
      throw api;
    }
  }
}
