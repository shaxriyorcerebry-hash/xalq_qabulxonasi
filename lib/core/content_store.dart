import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/content_api.dart';
import '../data/content_models.dart';
import 'json_x.dart';

/// Ma'lumot bo'limlari kontenti — server + qurilma keshi.
///
/// Ishlash tartibi:
///  1. Ilova ochilganda **keshdagi** nusxa darhol ko'rsatiladi (tarmoqni
///     kutmaydi — bo'lim bir zumda ochiladi).
///  2. Fonda serverdan yangilanadi; muvaffaqiyatli javob keshga yoziladi.
///  3. Tarmoq bo'lmasa oxirgi kesh ishlatiladi.
///
/// Qoidalar:
///  • Server `data: null` yuborsa — bo'lim **tozalanadi** (admin kontentni
///    o'chirgan bo'lishi mumkin), ekran «hali kiritilmagan» ko'rsatadi.
///  • Bitta bo'limning xatosi qolganlariga ta'sir qilmaydi.
class ContentStore extends ChangeNotifier {
  ContentStore._();
  static final ContentStore instance = ContentStore._();

  static const String _prefix = 'content_';

  /// Keshni qayta yuklashdan oldin kutiladigan eng kam vaqt.
  static const Duration refreshInterval = Duration(minutes: 15);

  final _api = ContentApi();
  SharedPreferences? _prefs;

  /// Xom `data` obyektlari — bo'lim kaliti bo'yicha.
  final Map<String, Map<String, dynamic>> _raw = {};

  /// Oxirgi muvaffaqiyatli yangilanish vaqti.
  DateTime? _lastRefresh;

  /// Birinchi yuklash tugadimi — ekranlar «yuklanmoqda» ni shundan biladi.
  bool _loaded = false;
  bool get loaded => _loaded;

  bool _refreshing = false;

  /// `main()` da bir marta: keshni o'qiydi, so'ng fonda yangilaydi.
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    for (final section in ContentApi.all) {
      final cached = _prefs!.getString('$_prefix$section');
      if (cached == null) continue;
      try {
        final decoded = jsonDecode(cached);
        if (decoded is Map) _raw[section] = decoded.cast<String, dynamic>();
      } catch (_) {
        // Buzuq kesh — e'tiborsiz qoldiriladi, serverdan qayta olinadi.
      }
    }
    _loaded = _raw.isNotEmpty;
    notifyListeners();
    // Tarmoqni kutmaymiz — ekran keshdan ochilaveradi.
    unawaited(refresh());
  }

  /// Serverdan yangilaydi. [force] `false` bo'lsa [refreshInterval] ichida
  /// takroriy chaqiruvlar e'tiborsiz qoldiriladi.
  Future<void> refresh({bool force = false}) async {
    if (_refreshing) return;
    if (!force && _lastRefresh != null && DateTime.now().difference(_lastRefresh!) < refreshInterval) {
      return;
    }
    _refreshing = true;
    var anyOk = false;

    for (final section in ContentApi.all) {
      try {
        final data = await _api.fetch(section);
        anyOk = true;
        if (data == null) {
          // Kontent o'chirilgan — bo'limni tozalaymiz.
          _raw.remove(section);
          await _prefs?.remove('$_prefix$section');
        } else {
          _raw[section] = data;
          await _prefs?.setString('$_prefix$section', jsonEncode(data));
        }
      } catch (_) {
        // Bu bo'lim olinmadi — keshdagi nusxa qoladi, qolgan bo'limlar davom etadi.
      }
    }

    _refreshing = false;
    if (anyOk) _lastRefresh = DateTime.now();
    _loaded = true;
    notifyListeners();
  }

  // ── Tayyor modellar ───────────────────────────────────────────────
  // Kontent yo'q bo'lsa `null` yoki bo'sh ro'yxat qaytadi — ekran
  // «ma'lumot hali kiritilmagan» ko'rinishini o'zi hal qiladi.

  List<ContentSectionItem> get sections {
    final items = _raw[ContentApi.sections]?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .where((e) => asBool(e['is_active'], fallback: true))
        .map((e) => ContentSectionItem.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  OrgContact? get contact {
    final d = _raw[ContentApi.config];
    return d == null ? null : OrgContact.fromJson(d);
  }

  ReceptionInfo? get reception {
    final d = _raw[ContentApi.reception];
    return d == null ? null : ReceptionInfo.fromJson(d);
  }

  ReceptionSchedule? get receptionSchedule {
    final d = _raw[ContentApi.receptionSchedule];
    return d == null ? null : ReceptionSchedule.fromJson(d);
  }

  MobileSchedule? get mobileSchedule {
    final d = _raw[ContentApi.mobileSchedule];
    return d == null ? null : MobileSchedule.fromJson(d);
  }

  List<FaqItem> get faq {
    final items = _raw[ContentApi.faq]?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((e) => FaqItem.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  List<ServiceItem> get services {
    final items = _raw[ContentApi.services]?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((e) => ServiceItem.fromJson(e.cast<String, dynamic>()))
        .toList();
  }
}
