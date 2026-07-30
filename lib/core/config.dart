/// Tarmoq (API) konfiguratsiyasi. Idoraga xos kontent — `data/app_data.dart` (AppConfig).
class ApiConfig {
  ApiConfig._();

  /// Jonli backend (qabulhona FastAPI).
  static const String apiBaseUrl = 'https://qabulxona.gennis.uz/api';

  /// Tarmoq timeout'lari.
  ///
  /// Mobil internetda (3G/sekin 4G) 8 soniya kam edi — ro'yxatdan o'tish
  /// «tarmoq xatosi» bilan tez-tez uzilardi. Ulanish uchun 15 s, javobni
  /// kutish uchun 25 s: server murojaat yozib, JWT qaytarishi vaqt oladi.
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 25);

  /// Vaqtinchalik uzilishlarda avtomatik qayta urinishlar soni.
  /// Faqat **xavfsiz** (qayta yuborilsa zarari yo'q) chaqiruvlar uchun.
  static const int retryCount = 2;

  /// Qayta urinishlar orasidagi kutish (har urinishda ikkilanadi).
  static const Duration retryDelay = Duration(milliseconds: 700);

  /// Navbat holati polling oralig'i.
  static const Duration queuePollInterval = Duration(seconds: 6);
}
