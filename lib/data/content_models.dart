import 'package:flutter/material.dart';

import '../core/json_x.dart';
import '../core/l10n.dart';

/// `GET /kiosk/info/*` javoblaridagi ko'p tilli matn: `{uz, ru, en}`.
///
/// Tarjima bo'lmasa **o'zbekchaga tushadi** — ekranda bo'sh joy qolmaydi.
typedef L10nText = Map<Lang, String>;

/// `{"uz": "...", "ru": "...", "en": "..."}` → [L10nText].
/// Server tekis satr yuborsa (eski format) u uchala tilga qo'yiladi.
L10nText parseL10n(dynamic v) {
  if (v is String) return {for (final l in Lang.values) l: v};
  if (v is! Map) return {for (final l in Lang.values) l: ''};
  final uz = '${v['uz'] ?? ''}';
  String pick(String key) {
    final s = v[key];
    return (s == null || '$s'.isEmpty) ? uz : '$s';
  }

  return {Lang.uz: uz, Lang.ru: pick('ru'), Lang.en: pick('en')};
}

/// Backend `icon` kalitlari → Material ikonkalari.
///
/// Ro'yxatda yo'q kalit uchun [fallback] qaytadi — yangi kalit qo'shilsa
/// ilova yiqilmaydi, shunchaki neytral ikonka ko'rsatadi.
IconData iconFromKey(String? key, {IconData fallback = Icons.info_outline}) {
  switch (key) {
    // Bo'limlar
    case 'assignment':
      return Icons.assignment_outlined;
    case 'schedule':
      return Icons.schedule;
    case 'co_present':
      return Icons.co_present_outlined;
    case 'tour':
      return Icons.tour_outlined;
    case 'help':
      return Icons.help_outline;
    case 'place':
      return Icons.place_outlined;
    case 'list':
    case 'topics':
      return Icons.list_alt_outlined;
    case 'services':
      return Icons.miscellaneous_services_outlined;
    // Tashkilotlar (sayyor qabul)
    case 'account_balance':
      return Icons.account_balance_outlined;
    case 'water_drop':
      return Icons.water_drop_outlined;
    case 'bolt':
      return Icons.bolt;
    case 'map':
      return Icons.map_outlined;
    case 'local_fire_department':
      return Icons.local_fire_department_outlined;
    case 'directions_bus':
      return Icons.directions_bus_outlined;
    case 'verified':
      return Icons.verified_outlined;
    case 'sports_soccer':
      return Icons.sports_soccer;
    case 'volunteer_activism':
      return Icons.volunteer_activism_outlined;
    case 'travel_explore':
      return Icons.travel_explore;
    case 'gavel':
      return Icons.gavel;
    case 'theater_comedy':
      return Icons.theater_comedy_outlined;
    case 'payments':
      return Icons.payments_outlined;
    case 'apartment':
      return Icons.apartment;
    case 'health_and_safety':
      return Icons.health_and_safety_outlined;
    case 'local_hospital':
      return Icons.local_hospital_outlined;
    case 'school':
      return Icons.school_outlined;
    case 'home_work':
      return Icons.home_work_outlined;
    case 'agriculture':
      return Icons.agriculture_outlined;
    case 'work':
      return Icons.work_outline;
    case 'family_restroom':
      return Icons.family_restroom;
    case 'engineering':
      return Icons.engineering_outlined;
    case 'car_repair':
      return Icons.car_repair;
    case 'shield':
      return Icons.shield_outlined;
    default:
      return fallback;
  }
}

/// `data.items[]` — bosh ekrandagi bo'lim kartasi (`/kiosk/info/sections`).
class ContentSectionItem {
  final String key;
  final IconData icon;
  final L10nText title;
  final L10nText desc;

  const ContentSectionItem({
    required this.key,
    required this.icon,
    required this.title,
    required this.desc,
  });

  factory ContentSectionItem.fromJson(Map<String, dynamic> j) => ContentSectionItem(
        key: '${j['key'] ?? ''}',
        icon: iconFromKey(j['icon'] as String?),
        title: parseL10n(j['title']),
        desc: parseL10n(j['desc']),
      );
}

/// `/kiosk/info/config` — idora nomi, manzil, telefonlar, ish vaqti.
class OrgContact {
  final L10nText fullName;
  final L10nText shortName;
  final L10nText address;
  final String phone;
  final String trustPhone;
  final L10nText workHours;
  final L10nText lawRef;

  const OrgContact({
    required this.fullName,
    required this.shortName,
    required this.address,
    required this.phone,
    required this.trustPhone,
    required this.workHours,
    required this.lawRef,
  });

  factory OrgContact.fromJson(Map<String, dynamic> j) => OrgContact(
        fullName: parseL10n(j['org_full_name']),
        shortName: parseL10n(j['org_short_name']),
        address: parseL10n(j['address']),
        phone: '${j['phone'] ?? ''}',
        trustPhone: '${j['trust_phone'] ?? ''}',
        workHours: parseL10n(j['work_hours']),
        lawRef: parseL10n(j['law_ref']),
      );
}

/// `/kiosk/info/reception` — qabul tartibi: bosqichlar, hujjatlar, izoh.
class ReceptionInfo {
  final List<L10nText> steps;
  final List<L10nText> docs;
  final L10nText note;

  const ReceptionInfo({required this.steps, required this.docs, required this.note});

  factory ReceptionInfo.fromJson(Map<String, dynamic> j) => ReceptionInfo(
        steps: (j['steps'] as List? ?? const []).map(parseL10n).toList(),
        docs: (j['docs'] as List? ?? const []).map(parseL10n).toList(),
        note: parseL10n(j['note']),
      );
}

/// `/kiosk/info/faq` — savol-javob.
class FaqItem {
  final L10nText question;
  final L10nText answer;

  const FaqItem({required this.question, required this.answer});

  factory FaqItem.fromJson(Map<String, dynamic> j) => FaqItem(
        question: parseL10n(j['question']),
        answer: parseL10n(j['answer']),
      );
}

/// `/kiosk/info/reception-schedule` — shaxsiy qabul: rahbar, lavozim, kun/vaqt.
class OfficialSchedule {
  final L10nText fullName;
  final L10nText position;
  final L10nText receptionDay;
  final String time;
  final String phone;

  const OfficialSchedule({
    required this.fullName,
    required this.position,
    required this.receptionDay,
    required this.time,
    required this.phone,
  });

  factory OfficialSchedule.fromJson(Map<String, dynamic> j) => OfficialSchedule(
        fullName: parseL10n(j['full_name']),
        position: parseL10n(j['position']),
        receptionDay: parseL10n(j['reception_day']),
        time: '${j['time'] ?? ''}',
        phone: '${j['phone'] ?? ''}',
      );
}

/// Shaxsiy qabul bo'limi — kirish matni + mansabdorlar ro'yxati.
class ReceptionSchedule {
  final L10nText intro;
  final L10nText note;
  final List<OfficialSchedule> officials;

  const ReceptionSchedule({required this.intro, required this.note, required this.officials});

  factory ReceptionSchedule.fromJson(Map<String, dynamic> j) => ReceptionSchedule(
        intro: parseL10n(j['intro']),
        note: parseL10n(j['note']),
        officials: (j['officials'] as List? ?? const [])
            .whereType<Map>()
            .where((o) => asBool(o['is_active'], fallback: true))
            .map((o) => OfficialSchedule.fromJson(o.cast<String, dynamic>()))
            .toList(),
      );
}

/// Sayyor qabulning bitta tashrifi.
class MobileVisit {
  /// Server ISO sana yuboradi (`2026-07-22`); ekranda `dd.MM.yyyy` ko'rinadi.
  final DateTime? date;
  final String rawDate;
  final L10nText region;
  final L10nText place;

  const MobileVisit({
    required this.date,
    required this.rawDate,
    required this.region,
    required this.place,
  });

  factory MobileVisit.fromJson(Map<String, dynamic> j) {
    final raw = '${j['date'] ?? ''}';
    return MobileVisit(
      date: DateTime.tryParse(raw),
      rawDate: raw,
      region: parseL10n(j['region']),
      place: parseL10n(j['place']),
    );
  }

  /// Ko'rsatish uchun sana — tahlil qilinmasa xom qiymat qaytadi.
  String get label => date == null
      ? rawDate
      : '${date!.day.toString().padLeft(2, '0')}.'
          '${date!.month.toString().padLeft(2, '0')}.${date!.year}';
}

/// Sayyor qabul o'tkazadigan tashkilot.
class MobileOrg {
  final IconData icon;
  final L10nText name;
  final List<MobileVisit> visits;

  const MobileOrg({required this.icon, required this.name, required this.visits});

  factory MobileOrg.fromJson(Map<String, dynamic> j) => MobileOrg(
        icon: iconFromKey(j['icon'] as String?, fallback: Icons.apartment),
        name: parseL10n(j['name']),
        visits: (j['visits'] as List? ?? const [])
            .whereType<Map>()
            .map((v) => MobileVisit.fromJson(v.cast<String, dynamic>()))
            .toList(),
      );
}

/// Sayyor qabul bo'limi — davr + tashkilotlar.
class MobileSchedule {
  final L10nText period;
  final List<MobileOrg> orgs;

  const MobileSchedule({required this.period, required this.orgs});

  factory MobileSchedule.fromJson(Map<String, dynamic> j) => MobileSchedule(
        period: parseL10n(j['period']),
        orgs: (j['orgs'] as List? ?? const [])
            .whereType<Map>()
            .map((o) => MobileOrg.fromJson(o.cast<String, dynamic>()))
            .toList(),
      );
}

/// `/kiosk/info/services` — ko'rsatiladigan xizmatlar.
class ServiceItem {
  final L10nText title;
  final L10nText desc;

  const ServiceItem({required this.title, required this.desc});

  factory ServiceItem.fromJson(Map<String, dynamic> j) => ServiceItem(
        title: parseL10n(j['title']),
        desc: parseL10n(j['desc']),
      );
}
