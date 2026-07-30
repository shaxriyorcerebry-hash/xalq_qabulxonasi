import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';

/// Sessiyani qurilmada saqlaydi — ilova yopilib ochilganda login, til va tema
/// tiklanadi.
///
/// **Tokenlar** (`access` + `refresh`) — `flutter_secure_storage`
/// (Android Keystore / iOS Keychain). Qolgan profil/sozlamalar —
/// `shared_preferences` (maxfiy emas).
class SessionStore {
  SessionStore._();

  static const _kToken = 'auth_token';
  static const _kRefresh = 'auth_refresh_token';
  static const _kPassport = 'auth_passport';
  static const _kName = 'auth_name';
  static const _kGuest = 'auth_guest';
  static const _kLang = 'pref_lang';
  static const _kDark = 'pref_dark';

  /// Ilova qulfi paroli — **qurilmada** (Keystore/Keychain) saqlanadi.
  /// ⚠️ Parol **serverda ham** saqlanadi (2026-07-27) — bu nusxa faqat
  /// ilovani qayta ochishdagi tezkor qulf uchun (oflayn tekshiruv).
  static const _kPassword = 'app_password';

  /// Profil rasmi — qurilmadagi fayl yo'li (lokal funksiya, serverga ketmaydi).
  static const _kAvatar = 'profile_avatar';

  static SharedPreferences? _prefs;
  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // Sinxron o'qish uchun kesh — init() da to'ldiriladi.
  static String? _cachedToken;
  static String? _cachedRefresh;
  static String? _cachedPassword;

  /// `main()` da bir marta chaqiriladi — secure storage'dan tokenlarni
  /// keshga oladi (restore() sinxron ishlashi uchun).
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    try {
      _cachedToken = await _secure.read(key: _kToken);
      _cachedRefresh = await _secure.read(key: _kRefresh);
      _cachedPassword = await _secure.read(key: _kPassword);
    } catch (_) {
      // Secure storage ba'zi muhitlarda (masalan eski emulyator) ishlamasligi
      // mumkin — sessiya tiklanmaydi, lekin ilova yiqilmaydi.
      _cachedToken = null;
      _cachedRefresh = null;
    }
  }

  static SharedPreferences? get _p => _prefs;

  // ── Sessiya ────────────────────────────────────────────────────────
  static String? get token => _cachedToken;
  static String? get refreshToken => _cachedRefresh;
  static String? get passport => _p?.getString(_kPassport);
  static String? get userName => _p?.getString(_kName);
  static bool get isGuest => _p?.getBool(_kGuest) ?? false;

  /// Ro'yxatdan o'tgan/login qilgan foydalanuvchi.
  static Future<void> saveSession({String? token, String? refreshToken, String? passport, String? name}) async {
    final p = _p;
    if (p == null) return;
    await p.setBool(_kGuest, false);
    if (passport != null) await p.setString(_kPassport, passport);
    if (name != null) await p.setString(_kName, name);
    try {
      if (token != null) {
        _cachedToken = token;
        await _secure.write(key: _kToken, value: token);
      }
      if (refreshToken != null) {
        _cachedRefresh = refreshToken;
        await _secure.write(key: _kRefresh, value: refreshToken);
      }
    } catch (_) {
      // Yozib bo'lmasa — sessiya faqat xotirada qoladi (restart'da login).
    }
  }

  /// Refresh oqimi yangi token juftini saqlaydi.
  static Future<void> updateTokens({required String token, String? refreshToken}) =>
      saveSession(token: token, refreshToken: refreshToken);

  // ── Ilova qulfi paroli (lokal) ─────────────────────────────────────
  static String? get password => _cachedPassword;
  static bool get hasPassword => (_cachedPassword ?? '').isNotEmpty;

  static Future<void> savePassword(String value) async {
    _cachedPassword = value;
    try {
      await _secure.write(key: _kPassword, value: value);
    } catch (_) {
      // Yozib bo'lmasa parol faqat shu sessiyada amal qiladi.
    }
  }

  static Future<void> clearPassword() async {
    _cachedPassword = null;
    try {
      await _secure.delete(key: _kPassword);
    } catch (_) {}
  }

  // ── Profil rasmi (lokal fayl yo'li) ────────────────────────────────
  static String? get avatarPath => _p?.getString(_kAvatar);

  static Future<void> saveAvatar(String? path) async {
    final p = _p;
    if (p == null) return;
    if (path == null) {
      await p.remove(_kAvatar);
    } else {
      await p.setString(_kAvatar, path);
    }
  }

  /// Mehmon rejimi — token yo'q, lekin kirgan holat saqlanadi.
  static Future<void> saveGuest() async {
    final p = _p;
    if (p == null) return;
    await p.setBool(_kGuest, true);
    await p.remove(_kPassport);
    await p.remove(_kName);
    await _clearTokens();
  }

  static Future<void> clearSession() async {
    final p = _p;
    if (p == null) return;
    await p.remove(_kPassport);
    await p.remove(_kName);
    await p.setBool(_kGuest, false);
    await _clearTokens();
  }

  static Future<void> _clearTokens() async {
    _cachedToken = null;
    _cachedRefresh = null;
    try {
      await _secure.delete(key: _kToken);
      await _secure.delete(key: _kRefresh);
    } catch (_) {}
  }

  // ── Sozlamalar (til/tema chiqib ketganda ham saqlanadi) ────────────
  static Lang? get lang {
    final v = _p?.getString(_kLang);
    if (v == null) return null;
    return Lang.values.where((l) => l.name == v).firstOrNull;
  }

  static Future<void> saveLang(Lang lang) async => _p?.setString(_kLang, lang.name);

  static bool? get isDark => _p?.getBool(_kDark);

  static Future<void> saveDark(bool value) async => _p?.setBool(_kDark, value);
}
