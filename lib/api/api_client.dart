import 'package:dio/dio.dart';

import '../core/config.dart';
import '../core/session_store.dart';

/// Tarmoq xatosi — UI unga qarab fallback/retry ko'rsatadi.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode, this.isNetwork = false});

  bool get isNotFound => statusCode == 404;

  /// Token eskirgan/yaroqsiz — UI login ekraniga qaytarishi kerak.
  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  /// Rate-limit (backend: login 5/daq, validate 10/daq) — "biroz kuting".
  bool get isRateLimited => statusCode == 429;

  /// Ulanib bo'lmadi yoki javob kelmadi (server javobi umuman yo'q).
  /// UI shunda «internetni tekshiring» deydi, «server xatosi» emas.
  final bool isNetwork;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Yagona Dio klient. Barcha API service'lar shundan foydalanadi.
class ApiClient {
  ApiClient._() {
    _installRetryInterceptor();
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

  /// Vaqtinchalik uzilishlarda so'rovni avtomatik qaytaradi.
  ///
  /// ⚠️ Faqat **ulanish** bosqichidagi xatolar qayta uriniladi
  /// (`connectionTimeout`, `connectionError`) — bunda so'rov serverga
  /// **yetib bormagan**, shuning uchun qayta yuborish xavfsiz.
  /// `receiveTimeout` da server so'rovni allaqachon qabul qilgan bo'lishi
  /// mumkin (masalan murojaat yozilgan), shuning uchun qaytarilmaydi —
  /// aks holda dublikat yaratilardi.
  void _installRetryInterceptor() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (e, handler) async {
          final retriable = e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.connectionError;
          final attempt = (e.requestOptions.extra['retry_attempt'] as int?) ?? 0;

          if (!retriable || attempt >= ApiConfig.retryCount) {
            return handler.next(e);
          }

          // Har urinishda kutish ikkilanadi (0.7s → 1.4s).
          await Future<void>.delayed(ApiConfig.retryDelay * (attempt + 1));
          final req = e.requestOptions;
          req.extra['retry_attempt'] = attempt + 1;
          try {
            return handler.resolve(await dio.fetch(req));
          } catch (_) {
            return handler.next(e);
          }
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
      // Server javobi umuman kelmagan → bu tarmoq muammosi.
      final isNetwork = error.response == null;
      return ApiException(
        detail ?? 'Tarmoq xatosi',
        statusCode: code,
        isNetwork: isNetwork,
      );
    }
    if (error is ApiException) return error;
    return ApiException(error.toString(), isNetwork: true);
  }
}
