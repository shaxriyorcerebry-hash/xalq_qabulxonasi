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

  /// Foydalanuvchi olgan talon (Navbat holati shu orqali jonli ko'rsatiladi).
  Ticket? _myTicket;

  Lang get lang => _lang;
  Tr get t => Tr(_lang);
  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get isAuthed => _authed;
  String? get userName => _userName;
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
  void login({String? name}) {
    _authed = true;
    _userName = name;
    notifyListeners();
  }

  void loginAsGuest() {
    _authed = true;
    _userName = null;
    notifyListeners();
  }

  void logout() {
    _authed = false;
    _userName = null;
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
