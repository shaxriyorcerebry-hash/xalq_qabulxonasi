import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/auth_api.dart';
import 'l10n.dart';
import 'profile_store.dart';
import 'session_store.dart';
import '../models/models.dart';

/// Ilova bo'ylab yagona holat: til, tema, autentifikatsiya va olingan talon.
///
/// Sessiya (token/profil) va sozlamalar (til/tema) `SessionStore` orqali
/// qurilmada saqlanadi — ilova yopilib ochilganda tiklanadi.
class AppState extends ChangeNotifier {
  Lang _lang = Lang.uz;
  ThemeMode _themeMode = ThemeMode.light;
  bool _authed = false;
  String? _userName;
  String? _passport;
  String? _token;

  /// AI suhbat sessiyasi (notify shart emas — chat ekrani o'zi boshqaradi).
  String? aiSessionId;

  /// Foydalanuvchi olgan talon (Navbat holati shu orqali jonli ko'rsatiladi).
  Ticket? _myTicket;

  Lang get lang => _lang;
  Tr get t => Tr(_lang);

  /// Backend faqat uz/ru qabul qiladi — en → uz.
  String get apiLang => _lang == Lang.ru ? 'ru' : 'uz';

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get isAuthed => _authed;
  String? get userName => _userName;
  String? get passport => _passport;
  String? get token => _token;

  /// Mehmon — tokeni yo'q, murojaat tarixi ko'rsatilmaydi.
  bool get isGuest => _authed && _token == null && _passport == null;
  Ticket? get myTicket => _myTicket;

  /// Profil rasmi — qurilmadagi fayl yo'li (lokal, serverga yuborilmaydi).
  String? _avatarPath;
  String? get avatarPath => _avatarPath;

  void setAvatar(String? path) {
    _avatarPath = path;
    SessionStore.saveAvatar(path);
    notifyListeners();
  }

  /// Ilova qulfi paroli qurilmada o'rnatilganmi.
  bool get hasPassword => SessionStore.hasPassword;

  /// Kiritilgan parol qurilmada saqlangani bilan mos keladimi.
  bool checkPassword(String value) => SessionStore.password == value;

  /// Parolni o'rnatadi/almashtiradi (lokal).
  Future<void> setPassword(String value) => SessionStore.savePassword(value);

  /// Saqlangan sessiya/sozlamalarni tiklaydi (`main()` da splashdan oldin).
  void restore() {
    _lang = SessionStore.lang ?? _lang;
    final dark = SessionStore.isDark;
    if (dark != null) _themeMode = dark ? ThemeMode.dark : ThemeMode.light;

    _token = SessionStore.token;
    _passport = SessionStore.passport;
    _userName = SessionStore.userName;
    _avatarPath = SessionStore.avatarPath;
    _authed = _token != null || _passport != null || SessionStore.isGuest;

    if (_token != null) ApiClient.instance.setToken(_token);
    notifyListeners();
  }

  void setLang(Lang lang) {
    if (_lang == lang) return;
    _lang = lang;
    SessionStore.saveLang(lang);
    notifyListeners();
  }

  void toggleTheme() => setDark(!isDark);

  void setDark(bool value) {
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    SessionStore.saveDark(value);
    notifyListeners();
  }

  /// Login/registratsiya muvaffaqiyatli tugagach chaqiriladi (ADR-021 —
  /// `/auth/login|register` javobidagi token jufti shu yerga uzatiladi).
  void login({String? passport, String? name, String? token, String? refreshToken}) {
    _authed = true;
    _passport = passport;
    _userName = name;
    _token = token;
    ApiClient.instance.setToken(token);
    SessionStore.saveSession(token: token, refreshToken: refreshToken, passport: passport, name: name);
    notifyListeners();
  }

  void loginAsGuest() {
    _authed = true;
    _userName = null;
    _passport = null;
    _token = null;
    ApiClient.instance.setToken(null);
    SessionStore.saveGuest();
    notifyListeners();
  }

  void logout() {
    // Backend sessiyasini ham yopamiz (xato bo'lsa ham lokal chiqamiz).
    AuthApi().logout();
    _authed = false;
    _userName = null;
    _passport = null;
    _token = null;
    aiSessionId = null;
    _myTicket = null;
    _avatarPath = null;
    ApiClient.instance.setToken(null);
    SessionStore.clearSession();
    // Profil rasmi va ilova paroli ham tozalanadi — qurilmada boshqa fuqaro
    // kirishi mumkin.
    SessionStore.saveAvatar(null);
    SessionStore.clearPassword();
    // Profil/hudud keshi ham — boshqa fuqaro kirganda eski ma'lumot
    // ekranda qolib ketmasin.
    ProfileStore.instance.clear();
    notifyListeners();
  }

  void setTicket(Ticket ticket) {
    _myTicket = ticket;
    notifyListeners();
  }

  void clearTicket() {
    _myTicket = null;
    notifyListeners();
  }
}
