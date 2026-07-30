import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Fuqaro **shu qurilmadan** yuborgan murojaatlar tafsiloti.
///
/// ## Nima uchun kerak
///
/// Ariza yuborishda fuqaro «kimga → yo'nalish → masala» ni tanlaydi va bu
/// `POST /applications` ga yuboriladi. Ammo `GET /applications/{id}` javobida
/// **yo'nalish va masala qaytmaydi** (backend shartnomasida bunday maydon
/// yo'q) — natijada murojaat tafsilotida fuqaro o'zi tanlagan yo'lni ko'ra
/// olmasdi.
///
/// Shu sababli tanlov yuborish paytida qurilmada saqlanadi va tafsilot
/// ekranida server ma'lumoti bilan **to'ldiriladi**.
///
/// ⚠️ Bu vaqtinchalik yechim: faqat shu telefonda yuborilgan murojaatlar
/// uchun ishlaydi. To'g'ri yechim — backend bu maydonlarni javobga qo'shishi
/// (Backend.md ga so'rov yozilgan). Server qaytara boshlagach, bu qatlam
/// avtomatik ortiqcha bo'lib qoladi: tafsilot ekrani avval serverga qaraydi.
class SubmissionStore {
  SubmissionStore._();

  static const _key = 'submitted_applications';

  /// Eng ko'pi bilan shuncha yozuv saqlanadi — eskilari o'chib boradi
  /// (cheksiz o'sib ketmasligi uchun).
  static const _maxEntries = 50;

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static Map<String, dynamic> _readAll() {
    final raw = _prefs?.getString(_key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? decoded.cast<String, dynamic>() : {};
    } catch (_) {
      return {};
    }
  }

  /// Murojaat yuborilgach chaqiriladi.
  ///
  /// **Id ham, nom ham** saqlanadi: id bo'yicha nom ma'lumotnomadan joriy
  /// tilda olinadi (til almashsa ham to'g'ri), nom esa ma'lumotnoma
  /// yuklanmagan holat uchun zaxira.
  static Future<void> save({
    required String number,
    String? receptionTarget,
    int? directionId,
    int? issueId,
    String? directionName,
    String? issueName,
  }) async {
    if (number.isEmpty) return;
    await init();
    final all = _readAll();
    all[number] = {
      'reception_target': receptionTarget,
      'direction_id': directionId,
      'issue_id': issueId,
      'direction': directionName,
      'issue': issueName,
    };

    // Chegaradan oshsa — eng eski yozuvlar olib tashlanadi.
    if (all.length > _maxEntries) {
      final keys = all.keys.toList();
      for (final k in keys.take(all.length - _maxEntries)) {
        all.remove(k);
      }
    }
    await _prefs?.setString(_key, jsonEncode(all));
  }

  /// Murojaat raqami bo'yicha saqlangan tanlov (topilmasa `null`).
  static SubmittedChoice? read(String number) {
    final entry = _readAll()[number];
    if (entry is! Map) return null;
    int? asInt(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}');
    return SubmittedChoice(
      receptionTarget: entry['reception_target'] as String?,
      directionId: asInt(entry['direction_id']),
      issueId: asInt(entry['issue_id']),
      directionName: '${entry['direction'] ?? ''}',
      issueName: '${entry['issue'] ?? ''}',
    );
  }
}

/// Yuborishda tanlangan yo'l.
class SubmittedChoice {
  final String? receptionTarget;

  /// Ma'lumotnomadan joriy tilda nom olish uchun (afzal usul).
  final int? directionId;
  final int? issueId;

  /// Ma'lumotnoma yuklanmagan holat uchun zaxira (yuborilgan paytdagi til).
  final String directionName;
  final String issueName;

  const SubmittedChoice({
    this.receptionTarget,
    this.directionId,
    this.issueId,
    this.directionName = '',
    this.issueName = '',
  });
}
