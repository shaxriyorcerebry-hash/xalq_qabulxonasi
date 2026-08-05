import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../api/queue_api.dart';
import '../core/l10n.dart';
import '../models/models.dart';

/// Yo'nalishlar va masalalar ma'lumotnomasi — `GET /kiosk/directions`.
///
/// ## Nima uchun kerak
///
/// Murojaat javobida (`/applications/{id}`, `/track/{number}`) yo'nalish
/// **`direction_id`** ko'rinishida keladi. Server `direction` obyektini
/// qo'shgan bo'lsa — undan o'qiladi; qo'shmagan bo'lsa (yoki eski yozuv
/// bo'lsa) shu ma'lumotnoma orqali **id → nom** aylantiriladi.
///
/// `/kiosk/directions` **tokensiz** ochiq, shuning uchun bu yechim mehmon
/// rejimida ham, holat tekshirish ekranida ham ishlaydi.
class DirectoryStore {
  DirectoryStore._();
  static final DirectoryStore instance = DirectoryStore._();

  static const _cacheKey = 'directions_cache';

  final _api = QueueApi();
  SharedPreferences? _prefs;

  /// `direction_id` → yo'nalish.
  final Map<int, Direction> _byId = {};

  /// `issue_id` → (nom uz/ru/en).
  final Map<int, Map<Lang, String>> _issueById = {};

  bool _loading = false;

  /// Keshni o'qiydi, so'ng fonda yangilaydi (tarmoq kutilmaydi).
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    final cached = _prefs!.getString(_cacheKey);
    if (cached != null) {
      try {
        final list = jsonDecode(cached);
        if (list is List) _fill(list.whereType<Map>().map((e) => Direction.fromJson(e.cast<String, dynamic>())));
      } catch (_) {
        // Buzuq kesh — serverdan qayta olinadi.
      }
    }
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final dirs = await _api.getDirections();
      if (dirs.isNotEmpty) {
        // Serverdagi to'liq ro'yxat bilan ALMASHTIRAMIZ — admin yo'nalish/masala
        // o'chirsa yoki qayta nomlasa, eski yozuv keshda qolib ketmasin.
        _byId.clear();
        _issueById.clear();
        _fill(dirs);
        await _prefs?.setString(_cacheKey, jsonEncode(dirs.map(_toJson).toList()));
      }
    } catch (_) {
      // Tarmoq yo'q — keshdagi nusxa ishlatiladi.
    } finally {
      _loading = false;
    }
  }

  void _fill(Iterable<Direction> dirs) {
    for (final d in dirs) {
      _byId[d.id] = d;
      for (final i in d.issues) {
        _issueById[i.id] = {
          Lang.uz: i.nameUz,
          Lang.ru: i.nameRu.isEmpty ? i.nameUz : i.nameRu,
          Lang.en: i.nameUz,
        };
      }
    }
  }

  Map<String, dynamic> _toJson(Direction d) => {
        'id': d.id,
        'name_uz': d.nameUz,
        'name_ru': d.nameRu,
        'department': d.department,
        'room_number': d.room,
        'sort_order': d.sortOrder,
        'issues': d.issues
            .map((i) => {'id': i.id, 'name_uz': i.nameUz, 'name_ru': i.nameRu})
            .toList(),
      };

  /// `direction_id` bo'yicha nom (topilmasa bo'sh satr).
  String directionName(int? id, Lang lang) {
    if (id == null) return '';
    final d = _byId[id];
    return d == null ? '' : d.name(lang);
  }

  /// `issue_id` bo'yicha nom (topilmasa bo'sh satr).
  String issueName(int? id, Lang lang) {
    if (id == null) return '';
    return _issueById[id]?[lang] ?? '';
  }
}
