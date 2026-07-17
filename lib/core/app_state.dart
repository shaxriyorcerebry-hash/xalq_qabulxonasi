import 'package:flutter/material.dart';

import 'l10n.dart';
import '../models/models.dart';

/// Ilova bo'ylab yagona holat: til, tema, autentifikatsiya va olingan talon.
/// Dizayn bosqichi — backend yo'q, hammasi xotirada.
class AppState extends ChangeNotifier {
  Lang _lang = Lang.uz;
  ThemeMode _themeMode = ThemeMode.light;
  bool _authed = false;
  String? _userName;
  String? _pinfl;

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
  String? get pinfl => _pinfl;
  Ticket? get myTicket => _myTicket;

  void setLang(Lang lang) {
    if (_lang == lang) return;
    _lang = lang;
    notifyListeners();
  }

  void toggleTheme() {
    _themeMode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setDark(bool value) {
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  /// Dizayn rejimi — har qanday kirish muvaffaqiyatli.
  /// BACKEND: PINFL register/login endpointi tayyor bo'lganda shu yerда ulanadi (ADR-010).
  void login({String? pinfl, String? name}) {
    _authed = true;
    _pinfl = pinfl;
    _userName = name;
    notifyListeners();
  }

  void loginAsGuest() {
    _authed = true;
    _userName = null;
    _pinfl = null;
    notifyListeners();
  }

  void logout() {
    _authed = false;
    _userName = null;
    _pinfl = null;
    aiSessionId = null;
    _myTicket = null;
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
