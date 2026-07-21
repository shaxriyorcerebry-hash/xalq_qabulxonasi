import 'package:dio/dio.dart';

import '../core/config.dart';
import '../core/session_store.dart';

/// Tarmoq xatosi — UI unga qarab fallback/retry ko'rsatadi.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});

  bool get isNotFound => statusCode == 404;

  /// Token eskirgan/yaroqsiz — UI login ekraniga qaytarishi kerak.
  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  /// Rate-limit (backend: login 5/daq, validate 10/daq) — "biroz kuting".
  bool get isRateLimited => statusCode == 429;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Yagona Dio klient. Barcha API service'lar shundan foydalanadi.
class ApiClient {
  ApiClient._() {
    _installRefreshInterceptor();
  }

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

  /// Interceptorsiz "toza" klient — refresh chaqiruvining o'zi 401 bo'lsa
  /// cheksiz sikl bo'lmasligi uchun.
  late final Dio bareDio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.apiBaseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {'Content-Type': 'application/json'},
      validateStatus: (s) => s != null && s < 500,
    ),
  );

  /// Fuqaro JWT — `/auth/login|register` bergan access token.
  String? _token;
  String? get token => _token;

  /// Tokenni o'rnatadi/o'chiradi. Keyingi barcha so'rovlarga
  /// `Authorization: Bearer …` qo'shiladi.
  void setToken(String? token) {
    _token = token;
    if (token == null || token.isEmpty) {
      dio.options.headers.remove('Authorization');
    } else {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  /// Token talab qiladigan chaqiruvlar shuni tekshiradi (mehmon rejimi).
  bool get hasToken => _token != null && _token!.isNotEmpty;

  /// 401 kelganda avtomatik refresh: yangi token juftini olib, asl so'rovni
  /// BIR marta qaytaradi. Muvaffaqiyatsiz bo'lsa 401 o'z holicha qaytadi —
  /// UI login ekraniga yo'naltiradi.
  void _installRefreshInterceptor() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onResponse: (response, handler) async {
          final isAuthPath = response.requestOptions.path.startsWith('/auth/');
          final alreadyRetried = response.requestOptions.extra['retried'] == true;
          final refreshToken = SessionStore.refreshToken;

          if (response.statusCode != 401 || isAuthPath || alreadyRetried || refreshToken == null) {
            return handler.next(response);
          }

          try {
            final res = await bareDio.post('/auth/refresh', data: {'refresh_token': refreshToken});
            if (res.statusCode == 200 && res.data is Map) {
              final data = (res.data as Map).cast<String, dynamic>();
              final newToken = '${data['access_token']}';
              final newRefresh = data['refresh_token'] as String?;
              setToken(newToken);
              await SessionStore.updateTokens(token: newToken, refreshToken: newRefresh);

              // Asl so'rovni yangi token bilan bir marta qaytaramiz.
              final req = response.requestOptions;
              req.headers['Authorization'] = 'Bearer $newToken';
              req.extra['retried'] = true;
              final retried = await dio.fetch(req);
              return handler.resolve(retried);
            }
          } catch (_) {
            // Refresh ham yiqildi — pastdagi 401 qaytadi.
          }
          return handler.next(response);
        },
      ),
    );
  }

  /// Dio xatosini bir xil `ApiException`ga aylantiradi.
  ApiException toApiException(Object error) {
    if (error is DioException) {
      final code = error.response?.statusCode;
      final data = error.response?.data;
      final detail = data is Map && data['detail'] != null ? '${data['detail']}' : error.message;
      return ApiException(detail ?? 'Tarmoq xatosi', statusCode: code);
    }
    if (error is ApiException) return error;
    return ApiException(error.toString());
  }
}
