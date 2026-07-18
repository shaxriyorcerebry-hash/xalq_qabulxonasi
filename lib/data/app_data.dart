import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../models/models.dart';

/// Idoraga xos qiymatlar (tilга bog'liq emas).
class AppConfig {
  static const String orgShort = 'Xalq qabulxonasi';
  static const String address = 'Nurafshon shahri, Toshkent viloyati';
  static const String phone = '(70) 100-00-00';
  static const String trustPhone = '1000';
  static const String email = 'info@xalqqabulxona.uz';
  static const String logoAsset = 'assets/images/xalq_qabulxona_icon.png';
}

/// Barcha demo kontent (dizayn bosqichi — hardcoded, 3 tilda).
class AppData {
  AppData._();

  // ── Info-home kartalari ───────────────────────────────────────────
  static const List<InfoCard> cards = [
    InfoCard(
      route: 'qabul',
      icon: Icons.assignment_turned_in_outlined,
      title: {Lang.uz: 'Qabul tartibi', Lang.ru: 'Порядок приёма', Lang.en: 'Reception'},
      desc: {
        Lang.uz: 'Qanday yozilish va kerakli hujjatlar',
        Lang.ru: 'Как записаться и какие документы',
        Lang.en: 'How to register and documents',
      },
    ),
    InfoCard(
      route: 'jadval',
      icon: Icons.schedule_outlined,
      title: {Lang.uz: 'Ish vaqti', Lang.ru: 'Часы работы', Lang.en: 'Schedule'},
      desc: {
        Lang.uz: 'Ish vaqti va qabul jadvali',
        Lang.ru: 'Часы работы и график приёма',
        Lang.en: 'Working hours and reception',
      },
    ),
    InfoCard(
      route: 'bolimlar',
      icon: Icons.apartment_outlined,
      title: {Lang.uz: "Bo'limlar", Lang.ru: 'Отделы', Lang.en: 'Departments'},
      desc: {
        Lang.uz: "Bo'limlar, mas'ullar va xonalar",
        Lang.ru: 'Отделы, ответственные и кабинеты',
        Lang.en: 'Departments, staff and rooms',
      },
    ),
    InfoCard(
      route: 'xizmatlar',
      icon: Icons.workspaces_outline,
      title: {Lang.uz: 'Xizmatlar', Lang.ru: 'Услуги', Lang.en: 'Services'},
      desc: {
        Lang.uz: "Ko'rsatiladigan xizmatlar ro'yxati",
        Lang.ru: 'Список предоставляемых услуг',
        Lang.en: 'List of provided services',
      },
    ),
    InfoCard(
      route: 'faq',
      icon: Icons.help_outline,
      title: {Lang.uz: 'Savol-javob', Lang.ru: 'Вопрос-ответ', Lang.en: 'FAQ'},
      desc: {
        Lang.uz: 'Ko\'p beriladigan savollar',
        Lang.ru: 'Часто задаваемые вопросы',
        Lang.en: 'Frequently asked questions',
      },
    ),
    InfoCard(
      route: 'contact',
      icon: Icons.place_outlined,
      title: {Lang.uz: "Bog'lanish", Lang.ru: 'Контакты', Lang.en: 'Contact'},
      desc: {
        Lang.uz: 'Manzil, telefon va ishonch telefoni',
        Lang.ru: 'Адрес, телефон и телефон доверия',
        Lang.en: 'Address, phone and trust line',
      },
    ),
  ];

  // ── Qabul bosqichlari ─────────────────────────────────────────────
  static const Map<Lang, List<String>> qabulSteps = {
    Lang.uz: [
      'Onlayn yoki kioskda navbat raqamini oling',
      'Kerakli hujjatlarni tayyorlang',
      'Belgilangan vaqtda kelib navbatingizni kuting',
      'Chaqirilganda ko\'rsatilgan xonaga kiring',
    ],
    Lang.ru: [
      'Возьмите талон онлайн или в киоске',
      'Подготовьте необходимые документы',
      'Придите в назначенное время и ожидайте',
      'При вызове пройдите в указанный кабинет',
    ],
    Lang.en: [
      'Get a ticket online or at the kiosk',
      'Prepare the required documents',
      'Arrive on time and wait for your turn',
      'When called, go to the indicated room',
    ],
  };

  static const Map<Lang, List<String>> qabulDocs = {
    Lang.uz: [
      'Shaxsni tasdiqlovchi hujjat (pasport / ID-karta)',
      'Murojaat (ariza) matni — yozma yoki og\'zaki',
      'Mavzuга oid qo\'shimcha hujjatlar (mavjud bo\'lsa)',
      'Ishonchnoma (vakil orqali murojaat qilinsa)',
    ],
    Lang.ru: [
      'Документ, удостоверяющий личность (паспорт / ID)',
      'Текст обращения (заявление) — письменно или устно',
      'Дополнительные документы по теме (при наличии)',
      'Доверенность (при обращении через представителя)',
    ],
    Lang.en: [
      'Identity document (passport / ID card)',
      'Text of the appeal — written or oral',
      'Additional related documents (if any)',
      'Power of attorney (if via a representative)',
    ],
  };

  // ── Ish vaqti [label, value] ──────────────────────────────────────
  static const Map<Lang, List<List<String>>> workRows = {
    Lang.uz: [
      ['Dushanba – Juma', '09:00 – 18:00'],
      ['Tushlik tanaffusi', '13:00 – 14:00'],
      ['Shanba', '09:00 – 13:00'],
      ['Yakshanba', 'Dam olish kuni'],
    ],
    Lang.ru: [
      ['Понедельник – Пятница', '09:00 – 18:00'],
      ['Обеденный перерыв', '13:00 – 14:00'],
      ['Суббота', '09:00 – 13:00'],
      ['Воскресенье', 'Выходной'],
    ],
    Lang.en: [
      ['Monday – Friday', '09:00 – 18:00'],
      ['Lunch break', '13:00 – 14:00'],
      ['Saturday', '09:00 – 13:00'],
      ['Sunday', 'Day off'],
    ],
  };

  // ── Qabul jadvali [lavozim, kun, soat] ────────────────────────────
  static const Map<Lang, List<List<String>>> jadval = {
    Lang.uz: [
      ['Rahbar', 'Dushanba', '10:00 – 12:00'],
      ["O'rinbosar", 'Chorshanba', '14:00 – 16:00'],
      ["Bo'lim boshlig'i", 'Payshanba', '09:00 – 11:00'],
      ['Yuridik maslahatchi', 'Juma', '15:00 – 17:00'],
    ],
    Lang.ru: [
      ['Руководитель', 'Понедельник', '10:00 – 12:00'],
      ['Заместитель', 'Среда', '14:00 – 16:00'],
      ['Начальник отдела', 'Четверг', '09:00 – 11:00'],
      ['Юрисконсульт', 'Пятница', '15:00 – 17:00'],
    ],
    Lang.en: [
      ['Head', 'Monday', '10:00 – 12:00'],
      ['Deputy', 'Wednesday', '14:00 – 16:00'],
      ['Department head', 'Thursday', '09:00 – 11:00'],
      ['Legal advisor', 'Friday', '15:00 – 17:00'],
    ],
  };

  // ── Bo'limlar [nom, mas'ul, xona, tel] ────────────────────────────
  static const Map<Lang, List<List<String>>> bolimlar = {
    Lang.uz: [
      ['Murojaatlarni qabul qilish', 'A. Karimov', '101', '(70) 200-00-01'],
      ['Yuridik masalalar', 'D. Rahimova', '102', '(70) 200-00-02'],
      ['Ijtimoiy himoya', 'S. Yusupov', '103', '(70) 200-00-03'],
      ['Uy-joy kommunal', 'N. Tosheva', '104', '(70) 200-00-04'],
      ['Nazorat va monitoring', 'B. Aliyev', '105', '(70) 200-00-05'],
    ],
    Lang.ru: [
      ['Приём обращений', 'А. Каримов', '101', '(70) 200-00-01'],
      ['Юридические вопросы', 'Д. Рахимова', '102', '(70) 200-00-02'],
      ['Социальная защита', 'С. Юсупов', '103', '(70) 200-00-03'],
      ['ЖКХ', 'Н. Тошева', '104', '(70) 200-00-04'],
      ['Контроль и мониторинг', 'Б. Алиев', '105', '(70) 200-00-05'],
    ],
    Lang.en: [
      ['Appeals reception', 'A. Karimov', '101', '(70) 200-00-01'],
      ['Legal affairs', 'D. Rahimova', '102', '(70) 200-00-02'],
      ['Social protection', 'S. Yusupov', '103', '(70) 200-00-03'],
      ['Housing & utilities', 'N. Tosheva', '104', '(70) 200-00-04'],
      ['Control & monitoring', 'B. Aliyev', '105', '(70) 200-00-05'],
    ],
  };

  // ── Xizmatlar [sarlavha, tavsif] ──────────────────────────────────
  static const Map<Lang, List<List<String>>> xizmatlar = {
    Lang.uz: [
      ['Yozma murojaatlarni qabul', 'Ariza, shikoyat va takliflarni ro\'yxatga olish'],
      ['Og\'zaki qabul', 'Fuqarolarni shaxsan qabul qilish'],
      ['Yuridik maslahat', 'Bepul huquqiy maslahat berish'],
      ['Murojaat holatini tekshirish', 'Berilgan murojaat qaysi bosqichda ekanini bilish'],
      ['Hujjatlarni rasmiylashtirish', 'Kerakli ma\'lumotnoma va hujjatlar'],
      ['Ishonch telefoni', 'Kunduzi va tunda qabul qilinadigan qo\'ng\'iroqlar'],
    ],
    Lang.ru: [
      ['Приём письменных обращений', 'Регистрация заявлений, жалоб и предложений'],
      ['Устный приём', 'Личный приём граждан'],
      ['Юридическая консультация', 'Бесплатная правовая помощь'],
      ['Проверка статуса обращения', 'Узнать, на каком этапе обращение'],
      ['Оформление документов', 'Необходимые справки и документы'],
      ['Телефон доверия', 'Приём звонков днём и ночью'],
    ],
    Lang.en: [
      ['Written appeals reception', 'Registration of applications and complaints'],
      ['In-person reception', 'Personal reception of citizens'],
      ['Legal consultation', 'Free legal assistance'],
      ['Appeal status check', 'Find out the stage of your appeal'],
      ['Document processing', 'Required certificates and documents'],
      ['Trust line', 'Calls accepted day and night'],
    ],
  };

  // ── FAQ [savol, javob] ────────────────────────────────────────────
  static const Map<Lang, List<List<String>>> faq = {
    Lang.uz: [
      ['Qabulga qanday yozilaman?', 'Onlayn ilova yoki zaldagi kiosk orqali navbat raqami olasiz. Belgilangan vaqtda keling.'],
      ['Qanday hujjatlar kerak?', 'Shaxsni tasdiqlovchi hujjat va murojaat matni. Qo\'shimcha hujjatlar mavzuга bog\'liq.'],
      ['Xizmatlar pullikmi?', 'Yo\'q, barcha xizmatlar mutlaqo bepul ko\'rsatiladi.'],
      ['Murojaat qancha vaqtda ko\'riladi?', 'Odatda 15 ish kuni ichida. Murakkab masalalar uzaytirilishi mumkin.'],
      ['Murojaatimni onlayn kuzata olamanmi?', 'Ha, "Navbat holati" bo\'limida talon raqamingiz orqali jonli kuzatasiz.'],
      ['Vakil orqali murojaat qilsa bo\'ladimi?', 'Ha, notarial tasdiqlangan ishonchnoma bilan vakil murojaat qilishi mumkin.'],
    ],
    Lang.ru: [
      ['Как записаться на приём?', 'Возьмите талон через приложение или киоск в зале. Приходите в назначенное время.'],
      ['Какие документы нужны?', 'Документ, удостоверяющий личность, и текст обращения. Прочее — по теме.'],
      ['Услуги платные?', 'Нет, все услуги предоставляются абсолютно бесплатно.'],
      ['Сколько рассматривается обращение?', 'Обычно в течение 15 рабочих дней. Сложные вопросы могут быть продлены.'],
      ['Можно ли отслеживать онлайн?', 'Да, в разделе «Статус очереди» по номеру талона в реальном времени.'],
      ['Можно через представителя?', 'Да, с нотариально заверенной доверенностью.'],
    ],
    Lang.en: [
      ['How do I register?', 'Get a ticket via the app or the kiosk in the hall. Arrive on time.'],
      ['What documents are needed?', 'An identity document and the text of your appeal. Others depend on the topic.'],
      ['Are the services paid?', 'No, all services are provided completely free of charge.'],
      ['How long is an appeal reviewed?', 'Usually within 15 working days. Complex cases may be extended.'],
      ['Can I track it online?', 'Yes, in the "Queue status" section by your ticket number, live.'],
      ['Can a representative apply?', 'Yes, with a notarized power of attorney.'],
    ],
  };

  // ── AI tayyor savollar ────────────────────────────────────────────
  static const Map<Lang, List<String>> chips = {
    Lang.uz: ['Qabulga qanday yozilaman?', 'Qanday hujjatlar kerak?', 'Ish vaqti qanday?', 'Xizmatlar bepulmi?'],
    Lang.ru: ['Как записаться?', 'Какие документы нужны?', 'Часы работы?', 'Услуги бесплатны?'],
    Lang.en: ['How do I register?', 'What documents are needed?', 'Working hours?', 'Are services free?'],
  };

  // ── Navbat yo'nalishlari (GET /kiosk/directions uchun demo fallback) ─
  static const List<Direction> directions = [
    Direction(id: 1, nameUz: 'Murojaatlarni qabul', nameRu: 'Приём обращений', department: 'Kotibiyat', room: '101', sortOrder: 1),
    Direction(id: 2, nameUz: 'Yuridik masalalar', nameRu: 'Юридические вопросы', department: 'Yuridik', room: '102', sortOrder: 2),
    Direction(id: 3, nameUz: 'Ijtimoiy himoya', nameRu: 'Социальная защита', department: 'Ijtimoiy', room: '103', sortOrder: 3),
    Direction(id: 4, nameUz: 'Uy-joy kommunal', nameRu: 'ЖКХ', department: 'Kommunal', room: '104', sortOrder: 4),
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

  // ── Navbat holati tablosidagi boshqa navbatlar (demo) ─────────────
  static const List<QueueEntry> otherQueues = [
    QueueEntry(number: 'A-046', position: 3, room: '101', status: TicketStatus.issued),
    QueueEntry(number: 'B-023', position: 5, room: '102', status: TicketStatus.issued),
    QueueEntry(number: 'C-012', position: 1, room: '103', status: TicketStatus.inService),
    QueueEntry(number: 'D-034', position: 7, room: '104', status: TicketStatus.issued),
    QueueEntry(number: 'A-044', position: 0, room: '101', status: TicketStatus.completed),
  ];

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

  // ── Murojaatlar (ADR-011 — hali API yo'q, mock) ───────────────────
  static List<Murojaat> demoMurojaatlar() {
    final now = DateTime.now();
    return [
      Murojaat(
        id: 'M-1042',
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
        directionName: 'Uy-joy kommunal',
        createdAt: now.subtract(const Duration(days: 6)),
        status: MurojaatStatus.bajarildiKutilmoqda,
        isbot: const {
          Lang.uz: 'Ma\'lumotnoma tayyorlandi va sizga SMS orqali yuborildi. 102-xonaga murojaat qiling.',
          Lang.ru: 'Справка подготовлена и отправлена вам по SMS. Обратитесь в кабинет 102.',
          Lang.en: 'The certificate was prepared and sent to you via SMS. Visit room 102.',
        },
        deadline: now.subtract(const Duration(days: 1)),
      ),
      Murojaat(
        id: 'M-1039',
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
        directionName: 'Yuridik masalalar',
        createdAt: now.subtract(const Duration(days: 3)),
        status: MurojaatStatus.jarayonda,
        deadline: now.add(const Duration(days: 9)),
      ),
      Murojaat(
        id: 'M-1051',
        title: const {
          Lang.uz: 'Ariza holati haqida',
          Lang.ru: 'О статусе заявления',
          Lang.en: 'Application status',
        },
        body: const {
          Lang.uz: 'Bergan arizam qaysi bosqichda ekanini bilmoqchiman.',
          Lang.ru: 'Хочу узнать, на каком этапе моё заявление.',
          Lang.en: 'I want to know the stage of my application.',
        },
        directionName: 'Murojaatlarni qabul',
        createdAt: now.subtract(const Duration(hours: 20)),
        status: MurojaatStatus.yangi,
        deadline: now.add(const Duration(days: 14)),
      ),
      Murojaat(
        id: 'M-1020',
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
        directionName: 'Ijtimoiy himoya',
        createdAt: now.subtract(const Duration(days: 20)),
        status: MurojaatStatus.bajarildi,
        deadline: now.subtract(const Duration(days: 10)),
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

    for (final f in AppData.faq[lang]!) {
      consider('${f[0]} ${f[1]}', f[1]);
    }
    for (final s in AppData.xizmatlar[lang]!) {
      consider('${s[0]} ${s[1]}', '${s[0]} — ${s[1]}.');
    }

    return bestScore >= 0.35 ? best : Tr(lang).aiOffline;
  }
}
