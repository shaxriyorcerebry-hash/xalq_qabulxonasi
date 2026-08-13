import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../api/auth_api.dart';
import '../api/geo_api.dart';

/// Profil ekrani ma'lumotlarining **qurilmadagi keshi**.
///
/// ## Nima uchun
///
/// Ilgari profil ekrani har ochilganda `GET /auth/me`, `GET /geo/regions` va
/// `GET /geo/districts` ni qaytadan so'rardi: fuqaro drawer'dan profilga har
/// kirganda ekran bo'sh turib, spinner aylanardi.
///
/// Yangi tartib:
/// * **Sovuq start** (ilova butunlay yopilib qayta ochilgan) — kesh darhol
///   ekranga chiqadi, so'ng bir marta serverdan yangilanadi;
/// * **shu ishga tushirish ichida** qayta kirilsa — faqat kesh (tarmoq yo'q);
/// * **fuqaro pastga tortsa** (pull-to-refresh) — majburan serverdan olinadi.
///
/// [syncedThisRun] jarayon qayta ishga tushganda o'z-o'zidan `false` bo'ladi —
/// aynan shu «sovuq startda bir marta yangilash» qoidasini beradi.
class ProfileStore {
  ProfileStore._();
  static final ProfileStore instance = ProfileStore._();

  static const _kProfile = 'profile_cache';
  static const _kRegions = 'geo_regions_cache';
  static const _kDistrictsPrefix = 'geo_districts_cache_';

  SharedPreferences? _prefs;

  /// Shu ishga tushirishda serverdan bir marta olinganmi.
  bool syncedThisRun = false;

  Future<void> init() async => _prefs ??= await SharedPreferences.getInstance();

  // ── O'qish ────────────────────────────────────────────────────────

  CitizenProfile? get profile => _read(
        _kProfile,
        (j) => CitizenProfile.fromJson(j as Map<String, dynamic>),
      );

  List<GeoPlace> get regions => _readList(_kRegions);

  List<GeoPlace> districts(int regionId) => _readList('$_kDistrictsPrefix$regionId');

  T? _read<T>(String key, T Function(Object) parse) {
    final raw = _prefs?.getString(key);
    if (raw == null) return null;
    try {
      return parse(jsonDecode(raw) as Object);
    } catch (_) {
      // Buzuq kesh — serverdan qayta olinadi.
      return null;
    }
  }

  List<GeoPlace> _readList(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => GeoPlace.fromJson(e.cast<String, dynamic>()))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  // ── Yozish ────────────────────────────────────────────────────────

  Future<void> saveProfile(CitizenProfile? p) async {
    if (p == null) return;
    await _prefs?.setString(_kProfile, jsonEncode(p.toJson()));
  }

  Future<void> saveRegions(List<GeoPlace> list) => _saveList(_kRegions, list);

  Future<void> saveDistricts(int regionId, List<GeoPlace> list) =>
      _saveList('$_kDistrictsPrefix$regionId', list);

  Future<void> _saveList(String key, List<GeoPlace> list) async {
    if (list.isEmpty) return;
    await _prefs?.setString(key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  /// Chiqishda tozalanadi — boshqa fuqaro kirganda eski profil ko'rinmasin.
  Future<void> clear() async {
    final p = _prefs;
    if (p == null) return;
    syncedThisRun = false;
    for (final key in p.getKeys().toList()) {
      if (key == _kProfile || key == _kRegions || key.startsWith(_kDistrictsPrefix)) {
        await p.remove(key);
      }
    }
  }
}
