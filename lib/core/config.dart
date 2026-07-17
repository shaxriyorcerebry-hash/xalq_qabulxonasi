/// Tarmoq (API) konfiguratsiyasi. Idoraga xos kontent — `data/app_data.dart` (AppConfig).
class ApiConfig {
  ApiConfig._();

  /// Jonli backend (qabulhona FastAPI).
  static const String apiBaseUrl = 'https://qabulxona.gennis.uz/api';

  /// Tarmoq timeout'lari.
  static const Duration connectTimeout = Duration(seconds: 8);
  static const Duration receiveTimeout = Duration(seconds: 8);

  /// Navbat holati polling oralig'i.
  static const Duration queuePollInterval = Duration(seconds: 6);
}
