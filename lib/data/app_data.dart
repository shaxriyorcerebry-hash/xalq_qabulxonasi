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
  static const String logoAsset = 'assets/images/xalq_qabulxona_icon.jpg';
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

  // ── Navbat yo'nalishlari ──────────────────────────────────────────
  static const List<Direction> directions = [
    Direction(
      code: 'A',
      icon: Icons.assignment_outlined,
      name: {Lang.uz: 'Murojaatlarni qabul', Lang.ru: 'Приём обращений', Lang.en: 'Appeals reception'},
      responsible: {Lang.uz: 'A. Karimov', Lang.ru: 'А. Каримов', Lang.en: 'A. Karimov'},
      room: '101',
      waitingCount: 3,
    ),
    Direction(
      code: 'B',
      icon: Icons.gavel_outlined,
      name: {Lang.uz: 'Yuridik masalalar', Lang.ru: 'Юридические вопросы', Lang.en: 'Legal affairs'},
      responsible: {Lang.uz: 'D. Rahimova', Lang.ru: 'Д. Рахимова', Lang.en: 'D. Rahimova'},
      room: '102',
      waitingCount: 5,
    ),
    Direction(
      code: 'C',
      icon: Icons.volunteer_activism_outlined,
      name: {Lang.uz: 'Ijtimoiy himoya', Lang.ru: 'Социальная защита', Lang.en: 'Social protection'},
      responsible: {Lang.uz: 'S. Yusupov', Lang.ru: 'С. Юсупов', Lang.en: 'S. Yusupov'},
      room: '103',
      waitingCount: 2,
    ),
    Direction(
      code: 'D',
      icon: Icons.home_work_outlined,
      name: {Lang.uz: 'Uy-joy kommunal', Lang.ru: 'ЖКХ', Lang.en: 'Housing & utilities'},
      responsible: {Lang.uz: 'N. Tosheva', Lang.ru: 'Н. Тошева', Lang.en: 'N. Tosheva'},
      room: '104',
      waitingCount: 7,
    ),
  ];

  // ── Navbat holati tablosidagi boshqa navbatlar (demo) ─────────────
  static const List<QueueEntry> otherQueues = [
    QueueEntry(number: 'A-046', peopleAhead: 3, room: '101', status: TicketStatus.waiting),
    QueueEntry(number: 'B-023', peopleAhead: 5, room: '102', status: TicketStatus.waiting),
    QueueEntry(number: 'C-012', peopleAhead: 1, room: '103', status: TicketStatus.serving),
    QueueEntry(number: 'D-034', peopleAhead: 7, room: '104', status: TicketStatus.waiting),
    QueueEntry(number: 'A-044', peopleAhead: 0, room: '101', status: TicketStatus.done),
  ];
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
