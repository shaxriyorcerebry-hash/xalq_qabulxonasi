import 'api_client.dart';

/// Auth natijasi — backend `{access_token, refresh_token, ..., user}` javobi.
class AuthResult {
  final String accessToken;
  final String? refreshToken;
  final String? name;
  final String? pinfl;
  final bool phoneVerified;

  const AuthResult({
    required this.accessToken,
    this.refreshToken,
    this.name,
    this.pinfl,
    this.phoneVerified = false,
  });

  factory AuthResult.fromJson(Map<String, dynamic> j, {String? pinfl}) {
    // Login → `user`, register → `citizen`. Ikkalasi ham qo'llab-quvvatlanadi.
    final user = j['user'] ?? j['citizen'];
    return AuthResult(
      accessToken: '${j['access_token']}',
      refreshToken: j['refresh_token'] as String?,
      name: user is Map ? user['full_name'] as String? : null,
      pinfl: pinfl ?? (user is Map ? user['pinfl'] as String? : null),
      phoneVerified: user is Map ? (user['phone_verified'] ?? false) as bool : false,
    );
  }
}

/// PINFL oldindan tekshiruv javobi (`POST /auth/pinfl/validate`).
///
/// `birthDate`/`gender` — PINFL'dan server ajratadi (klient ko'rsatishi mumkin,
/// register'da qayta yuborilmaydi).
class PinflCheck {
  final bool valid;
  final bool alreadyRegistered;
  final String? birthDate; // "1980-12-03"
  final String? gender; // "male" | "female"
  const PinflCheck({
    required this.valid,
    required this.alreadyRegistered,
    this.birthDate,
    this.gender,
  });
}

/// Fuqaro auth — **ADR-021: faqat PINFL** (OTP ham, parol ham yo'q).
///
/// Backend manzillari (2026-07-20 dan): `/auth/pinfl/validate` ·
/// `/auth/register` · `/auth/login {pinfl}` · `/auth/refresh` ·
/// `/auth/me` · `/auth/logout`. Eski `/auth/citizen/*` — o'chirilgan (404).
///
/// ✅ Prod deploy tayyor (2026-07-26) — `_live=true`. `false` faqat
/// offline/widget-test uchun qoldirilgan (demo token qaytaradi).
class AuthApi {
  final _client = ApiClient.instance;

  /// Backend jonli — `ApplicationsApi._live` bilan birga.
  static const bool _live = true;

  /// `POST /auth/pinfl/validate` — checksum + ro'yxatda bormi + tug'ilgan sana/jins.
  /// Rate-limit: 10/daq → 429.
  Future<PinflCheck> validatePinfl(String pinfl) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 250));
      return const PinflCheck(valid: true, alreadyRegistered: false, birthDate: '1990-01-01', gender: 'male');
    }
    final res = await _client.dio.post('/auth/pinfl/validate', data: {'pinfl': pinfl});
    if (res.statusCode == 429) throw const ApiException('rate_limited', statusCode: 429);
    if (res.statusCode == 422) throw const ApiException('invalid_pinfl', statusCode: 422);
    final d = res.data as Map;
    return PinflCheck(
      valid: (d['valid'] ?? false) as bool,
      alreadyRegistered: (d['already_registered'] ?? false) as bool,
      birthDate: d['birth_date'] as String?,
      gender: d['gender'] as String?,
    );
  }

  /// `POST /auth/register` — bitta so'rov → darhol token (OTP yo'q).
  ///
  /// Yashash hududi **`region_id`/`district_id`** (int, geo API'dan) bilan
  /// yuboriladi — online murojaat shu tumanga yo'naltiriladi (2026-07-26).
  /// Telefon **ixtiyoriy**. `409` = PINFL band → login oqimiga.
  Future<AuthResult> register({
    required String pinfl,
    required String name,
    String? phone,
    required int regionId,
    required int districtId,
    String? mahalla,
    String preferredLanguage = 'uz',
  }) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 400));
      return AuthResult(accessToken: 'demo-token', name: name, pinfl: pinfl);
    }
    final res = await _client.dio.post('/auth/register', data: {
      'pinfl': pinfl,
      'full_name': name,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'region_id': regionId,
      'district_id': districtId,
      if (mahalla != null && mahalla.isNotEmpty) 'mahalla': mahalla,
      'preferred_language': preferredLanguage,
    });
    if (res.statusCode == 429) throw const ApiException('rate_limited', statusCode: 429);
    if (res.statusCode == 409) throw const ApiException('already_registered', statusCode: 409);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiException('${res.data}', statusCode: res.statusCode);
    }
    return AuthResult.fromJson((res.data as Map).cast<String, dynamic>(), pinfl: pinfl);
  }

  /// `POST /auth/login {pinfl}` — `404` = ro'yxatdan o'tmagan,
  /// `422` = checksum xato, `429` = 5/daq rate-limit.
  Future<AuthResult> login(String pinfl) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 350));
      return AuthResult(accessToken: 'demo-token', pinfl: pinfl);
    }
    final res = await _client.dio.post('/auth/login', data: {'pinfl': pinfl});
    if (res.statusCode == 429) throw const ApiException('rate_limited', statusCode: 429);
    if (res.statusCode == 404) throw const ApiException('not_registered', statusCode: 404);
    if (res.statusCode == 422) throw const ApiException('invalid_pinfl', statusCode: 422);
    if (res.statusCode != 200) throw ApiException('${res.data}', statusCode: res.statusCode);
    return AuthResult.fromJson((res.data as Map).cast<String, dynamic>(), pinfl: pinfl);
  }

  /// `POST /auth/refresh` — javobda **yangi refresh ham** keladi, saqlash shart.
  /// ApiClient interceptor'i uchun alohida "toza" chaqiruv (retry-loop bo'lmasin).
  Future<AuthResult?> refresh(String refreshToken) async {
    if (!_live) return null;
    try {
      final res = await _client.bareDio.post('/auth/refresh', data: {'refresh_token': refreshToken});
      if (res.statusCode != 200) return null;
      return AuthResult.fromJson((res.data as Map).cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  /// `GET /auth/me` — profil.
  Future<Map<String, dynamic>?> me() async {
    if (!_live) return null;
    final res = await _client.dio.get('/auth/me');
    return res.statusCode == 200 ? (res.data as Map).cast<String, dynamic>() : null;
  }

  /// `POST /auth/logout` — xatoni yutamiz (lokal sessiya baribir tozalanadi).
  Future<void> logout() async {
    if (!_live) return;
    try {
      await _client.dio.post('/auth/logout');
    } catch (_) {}
  }
}
