import '../core/json_x.dart';
import 'api_client.dart';

/// Auth natijasi — backend `{access_token, refresh_token, ..., user}` javobi.
class AuthResult {
  final String accessToken;
  final String? refreshToken;
  final String? name;
  final String? passportSeries;
  final bool phoneVerified;

  const AuthResult({
    required this.accessToken,
    this.refreshToken,
    this.name,
    this.passportSeries,
    this.phoneVerified = false,
  });

  factory AuthResult.fromJson(Map<String, dynamic> j, {String? passportSeries}) {
    // Login → `user`, register → `citizen`. Ikkalasi ham qo'llab-quvvatlanadi.
    final user = j['user'] ?? j['citizen'];
    return AuthResult(
      accessToken: '${j['access_token']}',
      refreshToken: j['refresh_token'] as String?,
      name: user is Map ? user['full_name'] as String? : null,
      passportSeries: passportSeries ?? (user is Map ? user['passport_series'] as String? : null),
      phoneVerified: user is Map ? asBool(user['phone_verified']) : false,
    );
  }
}

/// `GET|PATCH /auth/me` javobi — fuqaro profili.
///
/// Hujjat raqami bu yerda **maskalangan** — server ochiq matnda qaytarmaydi,
/// shuning uchun ekranda faqat shu ko'rinish ishlatiladi.
class CitizenProfile {
  final String? fullName;
  final String? passportMasked;
  final String? phone;
  final bool phoneVerified;
  final String? address;
  final String? email;
  final int? regionId;
  final int? districtId;
  final String? preferredLanguage;

  /// Serverda parol o'rnatilganmi — profil ekranida «Parolni o'rnatish» va
  /// «Parolni o'zgartirish» matnini ajratish uchun.
  final bool hasPassword;

  const CitizenProfile({
    this.fullName,
    this.passportMasked,
    this.phone,
    this.phoneVerified = false,
    this.address,
    this.email,
    this.regionId,
    this.districtId,
    this.preferredLanguage,
    this.hasPassword = false,
  });

  factory CitizenProfile.fromJson(Map<String, dynamic> j) {
    // Javob `{citizen:{…}}` yoki to'g'ridan-to'g'ri obyekt bo'lishi mumkin.
    final m = (j['citizen'] ?? j['user'] ?? j) as Map;
    return CitizenProfile(
      fullName: m['full_name'] as String?,
      passportMasked: (m['passport_series_masked'] ?? m['passport_series'] ?? m['pinfl_masked']) as String?,
      phone: m['phone'] as String?,
      phoneVerified: asBool(m['phone_verified']),
      address: m['address'] as String?,
      email: m['email'] as String?,
      regionId: asInt(m['region_id']),
      districtId: asInt(m['district_id']),
      preferredLanguage: m['preferred_language'] as String?,
      hasPassword: asBool(m['has_password']),
    );
  }

  /// Qurilmadagi kesh uchun (`ProfileStore`) — `fromJson` bilan aynan
  /// teskari: shu maydonlardan qaytadan o'qiladi.
  Map<String, dynamic> toJson() => {
        'full_name': fullName,
        'passport_series_masked': passportMasked,
        'phone': phone,
        'phone_verified': phoneVerified,
        'address': address,
        'email': email,
        'region_id': regionId,
        'district_id': districtId,
        'preferred_language': preferredLanguage,
        'has_password': hasPassword,
      };
}

/// Passport seriya oldindan tekshiruv javobi (`POST /auth/passport/validate`).
///
/// ⚠️ JSHSHIR'dan farqli o'laroq passport seriyasi **tug'ilgan sana va jinsni
/// o'z ichiga olmaydi** — shuning uchun bu maydonlar javobda bo'lmaydi va
/// tug'ilgan sana register'da **fuqarodan so'raladi**.
class PassportCheck {
  final bool valid;
  final bool alreadyRegistered;
  const PassportCheck({required this.valid, required this.alreadyRegistered});
}

/// Fuqaro auth — **passport seriya** bilan (2026-07-30 platforma qarori).
///
/// Ilgari identifikator JSHSHIR (PINFL, 14 raqam) edi; endi **passport seriya**
/// (`AA1234567` — 2 harf + 7 raqam). Backend PINFL'ni orqaga moslik uchun
/// saqlaydi, lekin ilova faqat passport bilan ishlaydi.
///
/// Backend manzillari: `/auth/passport/validate` · `/auth/register` ·
/// `/auth/login {passport_series, password}` · `/auth/refresh` · `/auth/me` ·
/// `/auth/logout` · `/auth/change-password`.
///
/// ✅ Prod deploy tayyor (2026-07-26) — `_live=true`. `false` faqat
/// offline/widget-test uchun qoldirilgan (demo token qaytaradi).
class AuthApi {
  final _client = ApiClient.instance;

  /// Backend jonli — `ApplicationsApi._live` bilan birga.
  static const bool _live = true;

  /// Parolning eng kam uzunligi — **server ham aynan shuni talab qiladi**
  /// (`string_too_short`, min 6). Klient tomonda ham shu tekshiriladi, shunda
  /// fuqaro serverga bormasdan tushunarli xato oladi.
  static const int minPasswordLength = 6;

  /// F.I.Sh eng kam uzunligi — server talabi (min 5 belgi).
  static const int minNameLength = 5;

  /// Passport seriyasining uzunligi — server ham aynan shuni talab qiladi
  /// (`string_too_short`, min 9): 2 harf + 7 raqam, masalan `AA1234567`.
  static const int passportLength = 9;

  /// `POST /auth/passport/validate` — format + ro'yxatda bormi.
  /// Rate-limit: 10/daq → 429.
  ///
  /// `422` da server **aniq sabab** yozadi. Shu matn `ApiException.message` da
  /// saqlanadi va ekranda ko'rsatiladi — umumiy «xato» o'rniga.
  Future<PassportCheck> validatePassport(String series) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 250));
      return const PassportCheck(valid: true, alreadyRegistered: false);
    }
    final res = await _client.dio.post('/auth/passport/validate', data: {'passport_series': series});
    if (res.statusCode == 429) throw const ApiException('rate_limited', statusCode: 429);
    if (res.statusCode == 422) {
      final d = res.data;
      throw ApiException(_detailOf(d).isEmpty ? 'invalid_passport' : _detailOf(d), statusCode: 422);
    }
    final d = res.data as Map;
    return PassportCheck(
      valid: asBool(d['valid']),
      alreadyRegistered: asBool(d['already_registered']),
    );
  }

  /// `POST /auth/register` — bitta so'rov → darhol token (OTP yo'q).
  ///
  /// Yashash hududi **`region_id`/`district_id`** (int, geo API'dan) bilan
  /// yuboriladi — online murojaat shu tumanga yo'naltiriladi (2026-07-26).
  /// Telefon **ixtiyoriy**. `409` = passport band → login oqimiga.
  ///
  /// [password] — **serverda** saqlanadigan parol (2026-07-27 qarori).
  /// Eng kam uzunlik — [minPasswordLength]; server ham shuni talab qiladi.
  ///
  /// [birthDate] — fuqaro qo'lda kiritgan tug'ilgan sana. ⚠️ JSHSHIR'da sana
  /// kodlangan edi va server uni o'zi ajratardi; **passport seriyasida bunday
  /// ma'lumot yo'q**, shuning uchun sana endi majburiy so'raladi.
  Future<AuthResult> register({
    required String passportSeries,
    required String name,
    required String password,
    DateTime? birthDate,
    String? phone,
    required int regionId,
    required int districtId,
    String? mahalla,
    String preferredLanguage = 'uz',
  }) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 400));
      return AuthResult(accessToken: 'demo-token', name: name, passportSeries: passportSeries);
    }
    final res = await _client.dio.post('/auth/register', data: {
      'passport_series': passportSeries,
      'full_name': name,
      'password': password,
      if (birthDate != null) 'birth_date': _isoDate(birthDate),
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'region_id': regionId,
      'district_id': districtId,
      if (mahalla != null && mahalla.isNotEmpty) 'mahalla': mahalla,
      'preferred_language': preferredLanguage,
    });
    if (res.statusCode == 429) throw const ApiException('rate_limited', statusCode: 429);
    if (res.statusCode == 409) throw const ApiException('already_registered', statusCode: 409);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiException(_detailOf(res.data), statusCode: res.statusCode);
    }
    return AuthResult.fromJson((res.data as Map).cast<String, dynamic>(), passportSeries: passportSeries);
  }

  /// FastAPI xato javobidan **o'qilishi mumkin** matn ajratadi.
  ///
  /// Ikki shakl bo'ladi: `{"detail": "matn"}` va validatsiya xatolarida
  /// `{"detail": [{"loc": [...], "msg": "..."}]}`. Ikkinchisida birinchi
  /// xabar olinadi — xom JSON ekranga chiqmasligi uchun.
  static String _detailOf(dynamic data) {
    if (data is! Map) return '';
    final detail = data['detail'];
    if (detail is String) return detail;
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      if (first is Map && first['msg'] != null) return '${first['msg']}';
    }
    return '';
  }

  /// Backend kutadigan `YYYY-MM-DD` (vaqt mintaqasi qo'shilmaydi).
  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// `POST /auth/login {passport_series, password}` — `401` = parol noto'g'ri,
  /// `404` = ro'yxatdan o'tmagan, `422` = format xato,
  /// `429` = 5/daq rate-limit.
  ///
  /// [password] ixtiyoriy: parol o'rnatilmagan eski hisoblar (kiosk orqali
  /// ro'yxatdan o'tganlar) parolsiz kiraveradi — server orqaga moslikni saqlaydi.
  Future<AuthResult> login(String passportSeries, {String? password}) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 350));
      return AuthResult(accessToken: 'demo-token', passportSeries: passportSeries);
    }
    final res = await _client.dio.post('/auth/login', data: {
      'passport_series': passportSeries,
      if (password != null && password.isNotEmpty) 'password': password,
    });
    if (res.statusCode == 429) throw const ApiException('rate_limited', statusCode: 429);
    if (res.statusCode == 401) throw const ApiException('wrong_password', statusCode: 401);
    if (res.statusCode == 404) throw const ApiException('not_registered', statusCode: 404);
    if (res.statusCode == 422) {
      // Serverning aniq sababi saqlanadi («nazorat raqami noto'g'ri» kabi).
      final d = res.data;
      throw ApiException(
        d is Map && d['detail'] != null ? '${d['detail']}' : '',
        statusCode: 422,
      );
    }
    if (res.statusCode != 200) throw ApiException('${res.data}', statusCode: res.statusCode);
    return AuthResult.fromJson((res.data as Map).cast<String, dynamic>(), passportSeries: passportSeries);
  }

  /// `POST /auth/change-password {old_password, new_password}` —
  /// `200` muvaffaqiyat, `401` joriy parol noto'g'ri.
  Future<bool> changePassword({required String oldPassword, required String newPassword}) async {
    if (!_live) {
      await Future.delayed(const Duration(milliseconds: 300));
      return true;
    }
    final res = await _client.dio.post('/auth/change-password', data: {
      'old_password': oldPassword,
      'new_password': newPassword,
    });
    if (res.statusCode == 401) throw const ApiException('wrong_password', statusCode: 401);
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw ApiException('${res.data}', statusCode: res.statusCode);
    }
    return true;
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

  /// `GET /auth/me` — profil. Hujjat raqami javobda **maskalangan** keladi,
  /// ochiq matnda hech qachon qaytmaydi.
  Future<CitizenProfile?> me() async {
    if (!_live) return null;
    final res = await _client.dio.get('/auth/me');
    if (res.statusCode != 200 || res.data is! Map) return null;
    return CitizenProfile.fromJson((res.data as Map).cast<String, dynamic>());
  }

  /// `PATCH /auth/me` — profilni yangilash.
  ///
  /// O'zgartirsa bo'ladigan maydonlar: telefon, manzil, e-pochta, til va
  /// yashash hududi. **Passport seriyasi o'zgartirilmaydi** — u identifikator.
  /// Faqat berilgan maydonlar yuboriladi (qolganlari tegilmaydi).
  Future<CitizenProfile?> updateMe({
    String? phone,
    String? address,
    String? email,
    String? preferredLanguage,
    int? regionId,
    int? districtId,
  }) async {
    if (!_live) return null;
    final data = <String, dynamic>{
      'phone': ?phone,
      'address': ?address,
      'email': ?email,
      'preferred_language': ?preferredLanguage,
      'region_id': ?regionId,
      'district_id': ?districtId,
    };
    if (data.isEmpty) return null;

    final res = await _client.dio.patch('/auth/me', data: data);
    if (res.statusCode != 200 || res.data is! Map) {
      throw ApiException('${res.data}', statusCode: res.statusCode);
    }
    return CitizenProfile.fromJson((res.data as Map).cast<String, dynamic>());
  }

  /// `POST /auth/logout` — xatoni yutamiz (lokal sessiya baribir tozalanadi).
  Future<void> logout() async {
    if (!_live) return;
    try {
      await _client.dio.post('/auth/logout');
    } catch (_) {}
  }
}
