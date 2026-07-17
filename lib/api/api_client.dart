import 'package:dio/dio.dart';

import '../core/config.dart';

/// Tarmoq xatosi — UI unga qarab fallback/retry ko'rsatadi.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});

  bool get isNotFound => statusCode == 404;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Yagona Dio klient. Barcha API service'lar shundan foydalanadi.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  late final Dio dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.apiBaseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {'Content-Type': 'application/json'},
      // 4xx ni exception qilmaymiz — o'zimiz status bo'yicha ishlaymiz.
      validateStatus: (s) => s != null && s < 500,
    ),
  );

  /// Dio xatosini bir xil `ApiException`ga aylantiradi.
  ApiException toApiException(Object error) {
    if (error is DioException) {
      final code = error.response?.statusCode;
      final data = error.response?.data;
      final detail = data is Map && data['detail'] != null ? '${data['detail']}' : error.message;
      return ApiException(detail ?? 'Tarmoq xatosi', statusCode: code);
    }
    return ApiException(error.toString());
  }
}
