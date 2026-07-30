import '../data/content_models.dart';
import 'l10n.dart';

/// Qabul manzili uchun navbat oynasi — haftaning belgilangan kuni va soati.
///
/// Manba alohida sozlama emas, balki **shaxsiy qabul jadvali**
/// (`GET /kiosk/info/reception-schedule`): `reception_day` («Har haftaning
/// chorshanba kuni») + `time` («10:00 – 14:00»). Admin jadvalni o'zgartirsa,
/// navbat oynasi ham avtomatik siljiydi — ikkita joyda sozlash shart emas.
///
/// ## Qoida (2026-07-30)
///
/// Cheklov **jadvalda yozuvi bor** manzilga qo'llanadi:
///  • **Hokim qabuli** — jadvalda viloyat hokimi bor → navbat faqat o'sha kun/soatda
///  • **Prezident Xalq qabulxonasi** — hozir jadvalda **yo'q** → navbat **doim** olinadi
///
/// DevOps keyinchalik Prezident qabulxonasini shaxsiy qabul jadvaliga qo'shsa,
/// u ham **avtomatik** hokim kabi oyna bo'yicha ishlaydi — kodga tegish shart emas.
class ReceptionWindow {
  /// `DateTime.monday` … `DateTime.sunday`.
  final int weekday;

  /// Kun boshidan hisoblangan daqiqa (`10:00` → 600).
  final int startMinute;
  final int endMinute;

  /// Ekranda ko'rsatish uchun — **serverdan kelgan** matn (tilga mos).
  final String dayLabel;
  final String timeLabel;

  const ReceptionWindow({
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
    required this.dayLabel,
    required this.timeLabel,
  });

  /// Berilgan qabul manzili (`hokim` | `prezident`) uchun jadvaldagi yozuv.
  ///
  /// • `hokim` → **viloyat hokimi** (o'rinbosarlari emas). ⚠️ «hokim**ining**»
  ///   ham `hokimi` ni o'z ichiga oladi, shuning uchun o'rinbosar tekshiruvi
  ///   majburiy. Topilmasa — ro'yxatdagi birinchi **hokimiyat** yozuvi
  ///   (`sort_order` bo'yicha hokim birinchi turadi).
  /// • `prezident` → lavozimida «prezident» yoki «xalq qabulxonasi» bo'lgan
  ///   yozuv. Hozircha jadvalda bunday yozuv **yo'q** → `null` → cheklov yo'q.
  ///
  /// `null` qaytishi «cheklov qo'llanmaydi» degani.
  static OfficialSchedule? officialFor(ReceptionSchedule? schedule, String target) {
    final officials = schedule?.officials ?? const <OfficialSchedule>[];
    if (officials.isEmpty) return null;

    bool isPresidential(String p) => p.contains('prezident') || p.contains('xalq qabulxona');

    if (target == 'prezident') {
      for (final o in officials) {
        if (isPresidential(_normalize(o.position[Lang.uz] ?? ''))) return o;
      }
      return null;
    }

    for (final o in officials) {
      final p = _normalize(o.position[Lang.uz] ?? '');
      if (p.contains('hokimi') && !p.contains("o'rinbosar")) return o;
    }
    // Zaxira: lavozim nomlanishi o'zgargan bo'lsa ham prezident yozuvini
    // hokim deb olib qo'ymaymiz — noto'g'ri oyna cheklovi kelib chiqadi.
    for (final o in officials) {
      if (!isPresidential(_normalize(o.position[Lang.uz] ?? ''))) return o;
    }
    return null;
  }

  /// Jadvaldan navbat oynasini yig'adi. Yozuv topilmasa yoki kun/vaqtni o'qib
  /// bo'lmasa `null` qaytadi — chaqiruvchi bunda **cheklovni qo'llamaydi**
  /// (jadval noma'lum bo'lgani uchun fuqaroni to'sish noto'g'ri bo'lardi).
  static ReceptionWindow? forTarget(ReceptionSchedule? schedule, String target, Lang lang) {
    final o = officialFor(schedule, target);
    if (o == null) return null;

    final weekday = _parseWeekday(o.receptionDay[Lang.uz] ?? '') ??
        _parseWeekday(o.receptionDay[Lang.ru] ?? '');
    final range = _parseTimeRange(o.time);
    if (weekday == null || range == null) return null;

    return ReceptionWindow(
      weekday: weekday,
      startMinute: range.$1,
      endMinute: range.$2,
      dayLabel: o.receptionDay[lang] ?? o.receptionDay[Lang.uz] ?? '',
      timeLabel: o.time,
    );
  }

  /// Shu payt navbat olish mumkinmi.
  bool isOpenAt(DateTime now) {
    if (now.weekday != weekday) return false;
    final minutes = now.hour * 60 + now.minute;
    return minutes >= startMinute && minutes < endMinute;
  }

  /// Keyingi qabul boshlanadigan payt — «yopiq» xabarida ko'rsatiladi.
  DateTime nextOpening(DateTime from) {
    final startsToday = DateTime(from.year, from.month, from.day)
        .add(Duration(minutes: startMinute));
    if (from.weekday == weekday && from.isBefore(startsToday)) return startsToday;

    // Shu haftadagi kun o'tib ketgan bo'lsa — keyingi haftaga.
    var days = (weekday - from.weekday) % 7;
    if (days == 0) days = 7;
    return startsToday.add(Duration(days: days));
  }

  // ── Parsing ───────────────────────────────────────────────────────

  /// Apostroflarni bir xillashtiradi (`o'rinbosar` · `o‘rinbosar` · `o’rinbosar`).
  static String _normalize(String s) =>
      s.toLowerCase().replaceAll(RegExp('[‘’ʻʼ`´]'), "'");

  /// ⚠️ Tartib muhim: `seshanba`, `chorshanba`, `payshanba` **ichida** ham
  /// `shanba` bor — shuning uchun `shanba` eng oxirida tekshiriladi.
  static const Map<String, int> _uzDays = {
    'yakshanba': DateTime.sunday,
    'payshanba': DateTime.thursday,
    'chorshanba': DateTime.wednesday,
    'seshanba': DateTime.tuesday,
    'dushanba': DateTime.monday,
    'juma': DateTime.friday,
    'shanba': DateTime.saturday,
  };

  static const Map<String, int> _ruDays = {
    'воскресень': DateTime.sunday,
    'понедельник': DateTime.monday,
    'вторник': DateTime.tuesday,
    'сред': DateTime.wednesday,
    'четверг': DateTime.thursday,
    'пятниц': DateTime.friday,
    'суббот': DateTime.saturday,
  };

  static int? _parseWeekday(String raw) {
    final s = _normalize(raw);
    if (s.isEmpty) return null;
    for (final e in _uzDays.entries) {
      if (s.contains(e.key)) return e.value;
    }
    for (final e in _ruDays.entries) {
      if (s.contains(e.key)) return e.value;
    }
    return null;
  }

  /// `«10:00 – 14:00»` → `(600, 840)`. Ajratgich turli bo'lishi mumkin
  /// (`–`, `—`, `-`), soat bir xonali ham bo'ladi (`9:00`).
  static (int, int)? _parseTimeRange(String raw) {
    final m = RegExp(r'(\d{1,2})[:.](\d{2})').allMatches(raw).toList();
    if (m.length < 2) return null;

    int at(int i) {
      final h = int.parse(m[i].group(1)!);
      final min = int.parse(m[i].group(2)!);
      return h * 60 + min;
    }

    final start = at(0);
    final end = at(1);
    if (start >= end || end > 24 * 60) return null;
    return (start, end);
  }
}
