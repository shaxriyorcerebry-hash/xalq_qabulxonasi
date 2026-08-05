import 'package:flutter/material.dart';

import '../core/json_x.dart';
import '../core/l10n.dart';
import '../models/models.dart';
import 'info_data.dart';

/// Murojaat kategoriyasi (TZ — ierarxik, demo uchun tekis ro'yxat).
class AppCategory {
  final String id;
  final Map<Lang, String> name;
  final IconData icon;
  /// ADR-018 — muddat **daqiqada** (`sla_days` bekor qilindi). Kommunal
  /// kategoriyalar soatlarda (gaz 120 daq), boshqalari kunlarda (30 kun = 43200).
  final int slaMinutes;
  const AppCategory({required this.id, required this.name, required this.icon, required this.slaMinutes});

  /// Xodim qo'yadigan deadline uchun maksimal chegara (ADR-018 §6).
  Duration get sla => Duration(minutes: slaMinutes);

  /// `GET /categories` javob elementidan. `id` **int** keladi — matnga
  /// aylantiramiz (ariza yuborishda `int.tryParse` bilan qайta int qilinadi).
  /// Nomi bitta tilda keladi (`lang` parametri bo'yicha) — uchala tilga
  /// bir xil yoziladi. Ikonka nomga qarab taxminlanadi.
  factory AppCategory.fromApi(Map<String, dynamic> j) {
    final nm = '${j['name'] ?? ''}';
    return AppCategory(
      id: '${j['id']}',
      name: {for (final l in Lang.values) l: nm},
      icon: _iconFor(nm, '${j['icon'] ?? ''}'),
      slaMinutes: asInt(j['sla_minutes']) ?? 1440,
    );
  }

  /// Backend ikonka bermasa (`icon: null`) — kategoriya nomidan taxmin qilamiz.
  static IconData _iconFor(String name, [String hint = '']) {
    final s = '$hint $name'.toLowerCase();
    if (s.contains('suv') || s.contains('вода') || s.contains('water')) return Icons.water_drop_outlined;
    if (s.contains('gaz') || s.contains('газ') || s.contains('gas')) return Icons.local_fire_department_outlined;
    if (s.contains('elektr') || s.contains('электр') || s.contains('energ')) return Icons.bolt_outlined;
    if (s.contains("yo'l") || s.contains('yol') || s.contains('road') || s.contains('обод') || s.contains('obod')) return Icons.add_road_outlined;
    if (s.contains('uy') || s.contains('joy') || s.contains('жиль') || s.contains('housing') || s.contains('kommunal')) return Icons.home_work_outlined;
    if (s.contains('yer') || s.contains('quril') || s.contains('земл') || s.contains('land')) return Icons.terrain_outlined;
    if (s.contains('ijtimoiy') || s.contains('соц') || s.contains('social')) return Icons.volunteer_activism_outlined;
    if (s.contains('mehnat') || s.contains('труд') || s.contains('labor')) return Icons.work_outline;
    if (s.contains("sog'liq") || s.contains('sogliq') || s.contains('здрав') || s.contains('health')) return Icons.local_hospital_outlined;
    if (s.contains("ta'lim") || s.contains('talim') || s.contains('образ') || s.contains('educ')) return Icons.school_outlined;
    return Icons.category_outlined;
  }
}

/// Tuman + uning mahallalari (demo kaskad).
class District {
  final Map<Lang, String> name;
  final List<String> mahallas;
  const District({required this.name, required this.mahallas});
}

/// Viloyat + tumanlar (demo kaskad — TZ §2 hududiy ierarxiya).
class Region {
  final Map<Lang, String> name;
  final List<District> districts;
  const Region({required this.name, required this.districts});
}

/// Idoraga xos qiymatlar (tilга bog'liq emas).
class AppConfig {
  static const String orgShort = 'Toshkent viloyati Xalq qabulxonasi';
  // Raqamlar `info_kiosk` bilan bir xil (bitta idora).
  static const String address = 'Nurafshon shahri, Toshkent viloyati';
  static const String phone = '(71) 230-24-30';
  static const String trustPhone = '(71) 230-24-31';
  static const String email = 'info@xalqqabulxona.uz';
  static const String logoAsset = 'assets/images/xalq_qabulxona_icon.png';

  /// Qabulxona binosi koordinatasi (info_kiosk bilan bir xil) — kontakt
  /// bo'limidagi sputnik lokatsiya paneli uchun.
  static const double orgLat = 41.0245810;
  static const double orgLon = 69.3455854;

  /// Qabulxona atrofi xaritasi (OSM, info_kiosk'dan) — atrofdagi manzillar
  /// (masalan Prezident maktabi) bilan. Statik rasm: tarmoq kutilmaydi.
  static const String mapAsset = 'assets/images/office_map.png';

  /// Bino belgisining rasm ichidagi nisbiy o'rni (0..1).
  static const double mapPinX = 0.5979;
  static const double mapPinY = 0.5369;
}

/// Barcha demo kontent (dizayn bosqichi — hardcoded, 3 tilda).
class AppData {
  AppData._();

  // ── Murojaat kategoriyalari (TZ §10 — demo) ───────────────────────
  static const List<AppCategory> categories = [
    // Kommunal (shoshilinch) — soatlarda; qolganlari kunlarda (kun × 1440).
    AppCategory(id: 'utilities', icon: Icons.lightbulb_outline, slaMinutes: 120, name: {Lang.uz: 'Suv, gaz, elektr', Lang.ru: 'Вода, газ, электричество', Lang.en: 'Water, gas, electricity'}),
    AppCategory(id: 'amenities', icon: Icons.park_outlined, slaMinutes: 21600, name: {Lang.uz: 'Obodonlashtirish', Lang.ru: 'Благоустройство', Lang.en: 'Amenities'}),
    AppCategory(id: 'housing', icon: Icons.home_work_outlined, slaMinutes: 21600, name: {Lang.uz: 'Uy-joy va kommunal', Lang.ru: 'Жильё и ЖКХ', Lang.en: 'Housing & utilities'}),
    AppCategory(id: 'land', icon: Icons.terrain_outlined, slaMinutes: 43200, name: {Lang.uz: 'Yer va qurilish', Lang.ru: 'Земля и строительство', Lang.en: 'Land & construction'}),
    AppCategory(id: 'social', icon: Icons.volunteer_activism_outlined, slaMinutes: 21600, name: {Lang.uz: 'Ijtimoiy himoya', Lang.ru: 'Соцзащита', Lang.en: 'Social protection'}),
    AppCategory(id: 'labor', icon: Icons.work_outline, slaMinutes: 21600, name: {Lang.uz: 'Mehnat huquqlari', Lang.ru: 'Трудовые права', Lang.en: 'Labor rights'}),
    AppCategory(id: 'health', icon: Icons.local_hospital_outlined, slaMinutes: 14400, name: {Lang.uz: 'Sog\'liqni saqlash', Lang.ru: 'Здравоохранение', Lang.en: 'Healthcare'}),
    AppCategory(id: 'education', icon: Icons.school_outlined, slaMinutes: 14400, name: {Lang.uz: 'Ta\'lim', Lang.ru: 'Образование', Lang.en: 'Education'}),
    AppCategory(id: 'info', icon: Icons.help_outline, slaMinutes: 7200, name: {Lang.uz: 'Ma\'lumot so\'rovi', Lang.ru: 'Запрос информации', Lang.en: 'Information request'}),
    AppCategory(id: 'other', icon: Icons.more_horiz, slaMinutes: 21600, name: {Lang.uz: 'Boshqa', Lang.ru: 'Другое', Lang.en: 'Other'}),
  ];

  // ── Hududlar kaskadi (TZ §2 — demo) ───────────────────────────────
  static const List<Region> regions = [
    Region(
      name: {Lang.uz: 'Toshkent viloyati', Lang.ru: 'Ташкентская область', Lang.en: 'Tashkent region'},
      districts: [
        District(name: {Lang.uz: 'Nurafshon shahri', Lang.ru: 'г. Нурафшон', Lang.en: 'Nurafshon city'}, mahallas: ['Istiqbol MFY', 'Bunyodkor MFY', 'Navbahor MFY']),
        District(name: {Lang.uz: 'Chirchiq shahri', Lang.ru: 'г. Чирчик', Lang.en: 'Chirchiq city'}, mahallas: ['Yangihayot MFY', 'Sohil MFY', 'Do\'stlik MFY']),
        District(name: {Lang.uz: 'Zangiota tumani', Lang.ru: 'Зангиатинский район', Lang.en: 'Zangiota district'}, mahallas: ['Eshonguzar MFY', 'Nazarbek MFY', 'Turkiston MFY']),
        District(name: {Lang.uz: 'Qibray tumani', Lang.ru: 'Кибрайский район', Lang.en: 'Qibray district'}, mahallas: ['Salar MFY', 'Yalangoch MFY', 'Gulbahor MFY']),
      ],
    ),
    Region(
      name: {Lang.uz: 'Toshkent shahri', Lang.ru: 'г. Ташкент', Lang.en: 'Tashkent city'},
      districts: [
        District(name: {Lang.uz: 'Chilonzor tumani', Lang.ru: 'Чиланзарский район', Lang.en: 'Chilonzor district'}, mahallas: ['Chilonzor MFY', 'Guliston MFY', 'Novza MFY']),
        District(name: {Lang.uz: 'Yunusobod tumani', Lang.ru: 'Юнусабадский район', Lang.en: 'Yunusobod district'}, mahallas: ['Bodomzor MFY', 'Minor MFY', 'Amir Temur MFY']),
        District(name: {Lang.uz: 'Mirobod tumani', Lang.ru: 'Мирабадский район', Lang.en: 'Mirobod district'}, mahallas: ['Tinchlik MFY', 'Salar MFY', 'Oybek MFY']),
      ],
    ),
    Region(
      name: {Lang.uz: 'Samarqand viloyati', Lang.ru: 'Самаркандская область', Lang.en: 'Samarkand region'},
      districts: [
        District(name: {Lang.uz: 'Samarqand shahri', Lang.ru: 'г. Самарканд', Lang.en: 'Samarkand city'}, mahallas: ['Registon MFY', 'Bibixonim MFY', 'Sug\'diyona MFY']),
        District(name: {Lang.uz: 'Urgut tumani', Lang.ru: 'Ургутский район', Lang.en: 'Urgut district'}, mahallas: ['Bog\'ishamol MFY', 'Chorbog\' MFY', 'Yangiobod MFY']),
      ],
    ),
  ];

  // ── Navbat yo'nalishlari (GET /kiosk/directions uchun demo fallback) ─
  // ── Qabul manzillari (GET /kiosk/reception-points uchun demo fallback) ─
  static const List<ReceptionPoint> receptionPoints = [
    ReceptionPoint(id: 1, nameUz: 'Prezident Xalq qabulxonasi', nameRu: 'Народная приёмная Президента', roomNumber: '101', ticketPrefix: 'P', sortOrder: 1, receptionTarget: 'prezident'),
    ReceptionPoint(id: 2, nameUz: 'Hokim qabuli', nameRu: 'Приём хокима', roomNumber: '102', ticketPrefix: 'H', sortOrder: 2, receptionTarget: 'hokim'),
  ];

  static const List<Direction> directions = [
    Direction(id: 1, nameUz: 'Murojaatlarni qabul', nameRu: 'Приём обращений', department: 'Kotibiyat', room: '101', sortOrder: 1, issues: [
      Issue(id: 101, nameUz: 'Yozma murojaat topshirish', nameRu: 'Подать письменное обращение', sortOrder: 1),
      Issue(id: 102, nameUz: 'Oldingi murojaat holati', nameRu: 'Статус прежнего обращения', sortOrder: 2),
    ]),
    Direction(id: 2, nameUz: 'Yuridik masalalar', nameRu: 'Юридические вопросы', department: 'Yuridik', room: '102', sortOrder: 2, issues: [
      Issue(id: 201, nameUz: 'Sud qarori ijrosi', nameRu: 'Исполнение решения суда', sortOrder: 1),
      Issue(id: 202, nameUz: 'Yer/mulk nizolari', nameRu: 'Земельные/имущественные споры', sortOrder: 2),
      Issue(id: 203, nameUz: 'Huquqiy maslahat', nameRu: 'Юридическая консультация', sortOrder: 3),
    ]),
    Direction(id: 3, nameUz: 'Ijtimoiy himoya', nameRu: 'Социальная защита', department: 'Ijtimoiy', room: '103', sortOrder: 3, issues: [
      Issue(id: 301, nameUz: 'Nafaqa tayinlash', nameRu: 'Назначение пособия', sortOrder: 1),
      Issue(id: 302, nameUz: 'Nogironlik masalasi', nameRu: 'Вопрос инвалидности', sortOrder: 2),
      Issue(id: 303, nameUz: 'Moddiy yordam', nameRu: 'Материальная помощь', sortOrder: 3),
    ]),
    Direction(id: 4, nameUz: 'Uy-joy kommunal', nameRu: 'ЖКХ', department: 'Kommunal', room: '104', sortOrder: 4, issues: [
      Issue(id: 401, nameUz: 'Suv ta\'minoti', nameRu: 'Водоснабжение', sortOrder: 1),
      Issue(id: 402, nameUz: 'Elektr ta\'minoti', nameRu: 'Электроснабжение', sortOrder: 2),
      Issue(id: 403, nameUz: 'Gaz ta\'minoti', nameRu: 'Газоснабжение', sortOrder: 3),
      Issue(id: 404, nameUz: 'Yo\'l va obodonlashtirish', nameRu: 'Дороги и благоустройство', sortOrder: 4),
    ]),
  ];

  /// Yo'nalish ikonkasi (indeks bo'yicha — API ikonka bermaydi).
  static const List<IconData> directionIcons = [
    Icons.assignment_outlined,
    Icons.gavel_outlined,
    Icons.volunteer_activism_outlined,
    Icons.home_work_outlined,
    Icons.badge_outlined,
    Icons.apartment_outlined,
  ];

  static IconData directionIcon(int index) => directionIcons[index % directionIcons.length];

  // «Qolgan navbatlar» endi jonli — `GET /monitor/queue` (demo ro'yxat
  // olib tashlandi).

  /// Demo talon — tarmoq bo'lmasa "Navbat olish" shu bilan ishlaydi.
  static Ticket demoTicket(Direction dir, Lang lang) {
    final n = (dir.id * 7 + 38).toString().padLeft(3, '0');
    final prefix = String.fromCharCode(64 + dir.id); // 1→A, 2→B...
    return Ticket(
      number: '$prefix-$n',
      qrToken: 'demo-${dir.id}',
      qrUrl: 'https://qabulxona.gennis.uz/t/demo-${dir.id}',
      directionName: dir.name(lang),
      room: dir.room,
      position: 2 + dir.id,
      estimatedWaitMinutes: (2 + dir.id) * 4,
      status: TicketStatus.issued,
    );
  }

  /// Demo yo'nalish nomi — uchala tilga bir xil qiymat qo'yadi.
  static Map<Lang, String> _dir(String name) =>
      {for (final l in Lang.values) l: name};

  // ── Murojaatlar (ADR-011 / TZ §4 — hali API yo'q, mock) ───────────
  static List<Murojaat> demoMurojaatlar() {
    final now = DateTime.now();
    DateTime ago(int days) => now.subtract(Duration(days: days));

    return [
      // 1) Bajarildi — fuqaro tasdig'i kutilmoqda (COMPLETED)
      Murojaat(
        id: 'M-1042',
        number: 'XQ-2026-001042',
        title: const {
          Lang.uz: 'Uy-joy subsidiyasi masalasi',
          Lang.ru: 'Вопрос жилищной субсидии',
          Lang.en: 'Housing subsidy question',
        },
        body: const {
          Lang.uz: 'Subsidiya rasmiylashtirish uchun qanday hujjatlar kerakligini so\'radim.',
          Lang.ru: 'Спросил, какие документы нужны для оформления субсидии.',
          Lang.en: 'Asked which documents are needed to apply for the subsidy.',
        },
        category: const {Lang.uz: 'Uy-joy va kommunal', Lang.ru: 'Жильё и ЖКХ', Lang.en: 'Housing & utilities'},
        direction: _dir('Uy-joy kommunal bo\'limi'),
        priority: MurojaatPriority.normal,
        createdAt: ago(6),
        status: MurojaatStatus.bajarildi,
        response: const {
          Lang.uz: 'Ma\'lumotnoma tayyorlandi va sizga yuborildi. 102-xonaga murojaat qiling.',
          Lang.ru: 'Справка подготовлена и отправлена вам. Обратитесь в кабинет 102.',
          Lang.en: 'The certificate was prepared and sent to you. Visit room 102.',
        },
        deadline: now.add(const Duration(days: 2)),
        history: [
          StatusEvent(status: MurojaatStatus.yangi, at: ago(6)),
          StatusEvent(status: MurojaatStatus.biriktirildi, at: ago(6)),
          StatusEvent(status: MurojaatStatus.jarayonda, at: ago(4)),
          StatusEvent(status: MurojaatStatus.bajarildi, at: ago(1)),
        ],
      ),
      // 2) Jarayonda (IN_PROGRESS) — bekor qilib bo'lmaydi
      Murojaat(
        id: 'M-1039',
        number: 'XQ-2026-001039',
        title: const {
          Lang.uz: 'Ish haqi kechikishi',
          Lang.ru: 'Задержка заработной платы',
          Lang.en: 'Salary delay',
        },
        body: const {
          Lang.uz: 'Ish haqi 2 oydan beri to\'lanmayapti.',
          Lang.ru: 'Зарплата не выплачивается уже 2 месяца.',
          Lang.en: 'Salary has not been paid for 2 months.',
        },
        category: const {Lang.uz: 'Mehnat huquqlari', Lang.ru: 'Трудовые права', Lang.en: 'Labor rights'},
        direction: _dir('Yuridik masalalar bo\'limi'),
        priority: MurojaatPriority.urgent,
        createdAt: ago(3),
        status: MurojaatStatus.jarayonda,
        deadline: now.add(const Duration(days: 9)),
        history: [
          StatusEvent(status: MurojaatStatus.yangi, at: ago(3)),
          StatusEvent(status: MurojaatStatus.biriktirildi, at: ago(3)),
          StatusEvent(status: MurojaatStatus.korilmoqda, at: ago(2)),
          StatusEvent(status: MurojaatStatus.jarayonda, at: ago(1)),
        ],
      ),
      // 3) Ma'lumot kutilmoqda (PENDING_INFO) — fuqarodan javob so'ralgan
      Murojaat(
        id: 'M-1051',
        number: 'XQ-2026-001051',
        title: const {
          Lang.uz: 'Yer uchastkasi masalasi',
          Lang.ru: 'Вопрос земельного участка',
          Lang.en: 'Land plot question',
        },
        body: const {
          Lang.uz: 'Tomorqa yeri chegaralari bo\'yicha nizo.',
          Lang.ru: 'Спор по границам приусадебного участка.',
          Lang.en: 'Dispute over the boundaries of the plot.',
        },
        category: const {Lang.uz: 'Yer va qurilish', Lang.ru: 'Земля и строительство', Lang.en: 'Land & construction'},
        direction: _dir('Yer resurslari bo\'limi'),
        priority: MurojaatPriority.normal,
        createdAt: ago(2),
        status: MurojaatStatus.malumotKutilmoqda,
        response: const {
          Lang.uz: 'Kadastr hujjati nusxasini biriktiring.',
          Lang.ru: 'Приложите копию кадастрового документа.',
          Lang.en: 'Please attach a copy of the cadastral document.',
        },
        deadline: now.add(const Duration(days: 12)),
        history: [
          StatusEvent(status: MurojaatStatus.yangi, at: ago(2)),
          StatusEvent(status: MurojaatStatus.biriktirildi, at: ago(2)),
          StatusEvent(status: MurojaatStatus.malumotKutilmoqda, at: ago(1)),
        ],
      ),
      // 4) Yangi (NEW) — endigina yuborilgan
      Murojaat(
        id: 'M-1055',
        number: 'XQ-2026-001055',
        title: const {
          Lang.uz: 'Ko\'chada yoritish yo\'q',
          Lang.ru: 'Нет освещения на улице',
          Lang.en: 'No street lighting',
        },
        body: const {
          Lang.uz: 'Mahalladagi ko\'cha chiroqlari 2 haftadan beri ishlamayapti.',
          Lang.ru: 'Уличные фонари в махалле не работают уже 2 недели.',
          Lang.en: 'Street lamps in the neighborhood have not worked for 2 weeks.',
        },
        category: const {Lang.uz: 'Obodonlashtirish', Lang.ru: 'Благоустройство', Lang.en: 'Amenities'},
        direction: _dir('Murojaatlarni qabul bo\'limi'),
        priority: MurojaatPriority.normal,
        createdAt: now.subtract(const Duration(hours: 6)),
        status: MurojaatStatus.yangi,
        deadline: now.add(const Duration(days: 14)),
        history: [
          StatusEvent(status: MurojaatStatus.yangi, at: now.subtract(const Duration(hours: 6))),
        ],
      ),
      // 5) Yopildi (CLOSED) — fuqaro tasdiqlab, baho bergan
      Murojaat(
        id: 'M-1020',
        number: 'XQ-2026-001020',
        title: const {
          Lang.uz: 'Ijtimoiy nafaqa',
          Lang.ru: 'Социальное пособие',
          Lang.en: 'Social allowance',
        },
        body: const {
          Lang.uz: 'Nafaqa tayinlash bo\'yicha murojaat.',
          Lang.ru: 'Обращение по назначению пособия.',
          Lang.en: 'Appeal regarding allowance assignment.',
        },
        category: const {Lang.uz: 'Ijtimoiy himoya', Lang.ru: 'Соцзащита', Lang.en: 'Social protection'},
        direction: _dir('Ijtimoiy himoya bo\'limi'),
        priority: MurojaatPriority.normal,
        createdAt: ago(20),
        status: MurojaatStatus.yopildi,
        response: const {
          Lang.uz: 'Nafaqa tayinlandi, keyingi oydan boshlab to\'lanadi.',
          Lang.ru: 'Пособие назначено, выплата со следующего месяца.',
          Lang.en: 'The allowance was assigned, payable from next month.',
        },
        deadline: ago(6),
        rating: 5,
        history: [
          StatusEvent(status: MurojaatStatus.yangi, at: ago(20)),
          StatusEvent(status: MurojaatStatus.biriktirildi, at: ago(19)),
          StatusEvent(status: MurojaatStatus.jarayonda, at: ago(15)),
          StatusEvent(status: MurojaatStatus.bajarildi, at: ago(9)),
          StatusEvent(status: MurojaatStatus.yopildi, at: ago(7)),
        ],
      ),
    ];
  }
}

/// Oddiy offline AI — savolni FAQ va xizmatlar bilan so'z-mosligi bo'yicha solishtiradi.
class AiResponder {
  static Set<String> _tokens(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((w) => w.length > 2)
      .toSet();

  static String answer(String question, Lang lang) {
    final q = _tokens(question);
    if (q.isEmpty) return Tr(lang).aiOffline;

    String best = '';
    double bestScore = 0;

    void consider(String candidateText, String reply) {
      final c = _tokens(candidateText);
      if (c.isEmpty) return;
      final overlap = q.intersection(c).length;
      if (overlap == 0) return;
      final score = overlap / (q.length + 1) + overlap / (c.length + 1);
      if (score > bestScore) {
        bestScore = score;
        best = reply;
      }
    }

    for (final f in InfoData.faq[lang]!) {
      consider('${f[0]} ${f[1]}', f[1]);
    }
    for (final s in InfoData.xizmatlar[lang]!) {
      consider('${s[0]} ${s[1]}', '${s[0]} — ${s[1]}.');
    }

    return bestScore >= 0.35 ? best : Tr(lang).aiOffline;
  }
}
