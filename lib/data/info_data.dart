import 'package:flutter/material.dart';

import '../core/l10n.dart';

/// Ma'lumot bo'limi (bosh ekrandagi karta).
class InfoSection {
  final String id; // InfoPage.name bilan mos
  final IconData icon;
  final Map<Lang, String> title;
  final Map<Lang, String> desc;
  const InfoSection(this.id, this.icon, this.title, this.desc);
}

/// Shaxsan qabul qiluvchi rahbar: F.I.Sh, lavozim, qabul kuni/vaqti, telefon.
/// Ism va lavozimlar atoqli ot — har uch tilda o'zbekcha lotinda qoladi.
class QabulOfficial {
  final String name;
  final String position;
  final String day;
  final String time;
  final String phone;
  const QabulOfficial(this.name, this.position, this.day, this.time, this.phone);
}

/// Sayyor qabulning bitta chiqishi: sana, vaqt va joy.
/// Joy `—` bo'lsa — manbada hali belgilanmagan.
class SayyorVisit {
  final String date;
  final String time;
  final String place;
  const SayyorVisit(this.date, this.time, this.place);
}

/// Viloyat bo'ylab sayyor qabul o'tkazadigan tashkilot.
class SayyorOrg {
  final String name;
  final IconData icon;
  final List<SayyorVisit> visits;
  const SayyorOrg(this.name, this.icon, this.visits);
}

/// Ma'lumot bo'limlari kontenti — `info_kiosk` dan ko'chirildi (rasmiy ma'lumot).
/// AI maslahatchi bu yerda yo'q: u ilovada alohida tab sifatida mavjud.
class InfoData {
  InfoData._();

  // ── Bosh ekrandagi bo'limlar (info_kiosk home, AI'siz) ────────────
  static const List<InfoSection> sections = [
    // Ikonkalar — jiddiy (bir rangli) va bo'lim nomiga MOS:
    // tartib-qoidalar → ro'yxat, shaxsiy qabul → qo'l siqish, sayyor →
    // xarita, savollar → savol belgisi, manzil → joylashuv.
    InfoSection('qabul', Icons.fact_check_outlined, {
      Lang.uz: 'Qabul tartibi',
      Lang.ru: 'Порядок приёма',
      Lang.en: 'Reception procedure',
    }, {
      Lang.uz: 'Fuqarolarni qabul qilish qoidalari va kerakli hujjatlar',
      Lang.ru: 'Правила приёма граждан и необходимые документы',
      Lang.en: 'Rules for receiving citizens and required documents',
    }),
    // «Ish vaqti va qabul jadvali» bo'limi olib tashlandi — ichidagi 2 bo'lim
    // («Shaxsiy qabul» + «Sayyor qabul») asosiy ma'lumotga chiqarildi.
    InfoSection('shaxsiy', Icons.handshake_outlined, {
      Lang.uz: 'Shaxsiy qabul',
      Lang.ru: 'Личный приём',
      Lang.en: 'In-person reception',
    }, {
      Lang.uz: "Viloyat hokimi va o'rinbosarlari qabuli",
      Lang.ru: 'Приём хокима области и его заместителей',
      Lang.en: 'Reception by the governor and deputies',
    }),
    InfoSection('sayyor', Icons.map_outlined, {
      Lang.uz: 'Sayyor qabul',
      Lang.ru: 'Выездной приём',
      Lang.en: 'Mobile reception',
    }, {
      Lang.uz: 'Tashkilotlarning hududlardagi sayyor qabullari',
      Lang.ru: 'Выездные приёмы организаций в районах',
      Lang.en: 'On-site receptions across districts',
    }),
    InfoSection('faq', Icons.quiz_outlined, {
      Lang.uz: "Ko'p beriladigan savollar",
      Lang.ru: 'Частые вопросы',
      Lang.en: 'FAQ',
    }, {
      Lang.uz: "Eng ko'p so'raladigan savollarga javoblar",
      Lang.ru: 'Ответы на самые частые вопросы',
      Lang.en: 'Answers to the most common questions',
    }),
    InfoSection('contact', Icons.place_outlined, {
      Lang.uz: "Bog'lanish va manzil",
      Lang.ru: 'Контакты и адрес',
      Lang.en: 'Contact & address',
    }, {
      Lang.uz: 'Manzil, telefon, ishonch telefoni va xarita',
      Lang.ru: 'Адрес, телефон, телефон доверия и карта',
      Lang.en: 'Address, phone, helpline and map',
    }),
  ];

  // ── Qabul tartibi ────────────────────────────────────────────────
  static const Map<Lang, List<String>> qabulSteps = {
    Lang.uz: [
      "Qabulxona xodimiga murojaat qiling va shaxsingizni tasdiqlovchi hujjatni ko'rsating.",
      "Murojaatingiz ro'yxatga olinadi va sizga navbat raqami beriladi.",
      "Mas'ul xodim yoki rahbar qabuliga yo'naltirilasiz.",
      "Murojaat natijasi bo'yicha belgilangan muddatda yozma yoki og'zaki javob olasiz.",
    ],
    Lang.ru: [
      'Обратитесь к сотруднику приёмной и предъявите документ, удостоверяющий личность.',
      'Ваше обращение регистрируется, вам выдаётся номер очереди.',
      'Вас направляют на приём к ответственному сотруднику или руководителю.',
      'В установленный срок вы получаете письменный или устный ответ по результатам обращения.',
    ],
    Lang.en: [
      'Approach the reception staff and present an identity document.',
      'Your appeal is registered and you receive a queue number.',
      'You are directed to the responsible officer or a manager.',
      'You receive a written or verbal response within the established period.',
    ],
  };

  static const Map<Lang, List<String>> qabulDocs = {
    Lang.uz: [
      'Pasport yoki ID-karta (shaxsni tasdiqlovchi hujjat)',
      'Yozma murojaat matni (ariza, shikoyat yoki taklif)',
      'Vakil orqali murojaatda — ishonchnoma',
      "Avvalgi murojaatlarga oid hujjatlar (mavjud bo'lsa)",
    ],
    Lang.ru: [
      'Паспорт или ID-карта (документ, удостоверяющий личность)',
      'Текст письменного обращения (заявление, жалоба или предложение)',
      'При обращении через представителя — доверенность',
      'Документы по предыдущим обращениям (при наличии)',
    ],
    Lang.en: [
      'Passport or ID card (identity document)',
      'Written appeal text (application, complaint or proposal)',
      'If applying via a representative — power of attorney',
      'Documents related to previous appeals (if any)',
    ],
  };

  // ── Ish vaqti [nom, qiymat] ──────────────────────────────────────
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

  // ── Shaxsiy qabul: viloyat hokimi va o'rinbosarlari ──────────────
  static const List<QabulOfficial> shaxsiyQabul = [
    QabulOfficial(
      'Mirzayev Zoyir Toirovich',
      'Toshkent viloyati hokimi',
      'Har haftaning chorshanba kuni',
      '10:00 – 14:00',
      '71-232-80-73',
    ),
    QabulOfficial(
      "Tursunov Otabek Ravshanbek o'g'li",
      "Viloyat hokimining moliya-iqtisod va kambag'allikni qisqartirish "
          "masalalari bo'yicha birinchi o'rinbosari",
      'Har haftaning seshanba kuni',
      '14:00 – 16:00',
      '71-232-80-71',
    ),
    QabulOfficial(
      'Qoraboyev Xurshid Abdivahobovich',
      "Viloyat hokimining qishloq va suv xo'jaligi masalalari bo'yicha "
          "o'rinbosari",
      'Har haftaning juma kuni',
      '15:00 – 17:00',
      '71-232-80-44',
    ),
    QabulOfficial(
      'Mahmudov Shukurulla Nasimxonovich',
      "Viloyat hokimining qurilish, kommunikatsiyalar, kommunal xo'jalik, "
          "ekologiya va ko'kalamzorlashtirish masalalari bo'yicha o'rinbosari",
      'Har haftaning seshanba kuni',
      '10:00 – 12:00',
      '71-232-80-42',
    ),
    QabulOfficial(
      'Mamajonov Jahongir Anvarjonovich',
      "Viloyat hokimining investitsiyalar, sanoat va savdo masalalari "
          "bo'yicha o'rinbosari",
      'Har haftaning dushanba kuni',
      '14:00 – 16:00',
      '99-301-19-90',
    ),
    QabulOfficial(
      'Sultanbekov Otabek Sabirovich',
      "Viloyat hokimining yoshlar siyosati, ijtimoiy rivojlantirish va "
          "ma'naviy-ma'rifiy ishlar bo'yicha o'rinbosari",
      'Har haftaning juma kuni',
      '9:00 – 11:00',
      '71-232-80-87',
    ),
    QabulOfficial(
      'Babajanov Djamshid Xakimovich',
      "Viloyat hokimining turizm, madaniyat, madaniy meros va ommaviy "
          "kommunikatsiyalar masalalari bo'yicha o'rinbosari",
      'Har haftaning payshanba kuni',
      '15:00 – 17:00',
      '99-313-43-99',
    ),
    QabulOfficial(
      'Arzikulov Ilxomjon Nizomiddinovich',
      "Viloyat hokimining jamoat va diniy tashkilotlar bilan aloqalar "
          "bo'yicha o'rinbosari",
      'Har haftaning dushanba kuni',
      '11:00 – 13:00',
      '71-232-80-30',
    ),
    QabulOfficial(
      'Normirzayeva Nilufar Anvarjanovna',
      "Viloyat hokimining o'rinbosari — oila va xotin-qizlar boshqarmasi "
          "boshlig'i",
      'Har haftaning payshanba kuni',
      '10:00 – 12:00',
      '71-232-80-71',
    ),
  ];

  // ── Sayyor qabul (2026, 3-chorak) ────────────────────────────────
  static const List<SayyorOrg> sayyorQabul = [
    SayyorOrg('Agrobank', Icons.account_balance_outlined, [
      SayyorVisit('17.07.2026', '11:00', 'Hududiy agrobank binosi'),
      SayyorVisit('20.07.2026', '11:00', 'Yuqori Chirchiq tumani'),
      SayyorVisit('17.08.2026', '11:00', '—'),
      SayyorVisit('18.08.2026', '11:00', 'Quyi Chirchiq tumani'),
      SayyorVisit('15.09.2026', '11:00', 'Ohangaron tumani'),
      SayyorVisit('16.09.2026', '11:00', 'Bekobod tumani'),
    ]),
    SayyorOrg("Suv ta'minoti", Icons.water_drop_outlined, [
      SayyorVisit('07.07.2026', '11:00', 'Ohangaron tumani'),
      SayyorVisit('21.07.2026', '11:00', 'Bekobod shahri'),
      SayyorVisit('04.08.2026', '11:00', 'Chirchiq shahri'),
      SayyorVisit('25.08.2026', '11:00', 'Ohangaron shahri'),
      SayyorVisit('08.09.2026', '11:00', 'Ohangaron shahri'),
    ]),
    SayyorOrg('Elektr tarmoqlari', Icons.bolt, [
      SayyorVisit('15.07.2026', '10:00', 'Olmaliq shahri'),
      SayyorVisit('29.07.2026', '10:00', 'Ohangaron tumani'),
      SayyorVisit('12.08.2026', '10:00', 'Ohangaron shahri'),
      SayyorVisit('26.08.2026', '10:00', 'Piskent tumani'),
      SayyorVisit('16.09.2026', '10:00', "O'rta Chirchiq tumani"),
      SayyorVisit('23.09.2026', '10:00', 'Nurafshon shahri'),
    ]),
    SayyorOrg('Kadastr palatasi', Icons.map_outlined, [
      SayyorVisit('09.07.2026', '10:00', 'Toshkent tumani'),
      SayyorVisit('22.07.2026', '10:00', "Xo'jakent MFY binosi"),
      SayyorVisit('13.08.2026', '11:00', 'Chirchiq shahri'),
      SayyorVisit('20.08.2026', '11:00', 'Yuqori Chirchiq tumani'),
      SayyorVisit('17.09.2026', '11:00', 'Yuqori Chirchiq tumani'),
      SayyorVisit('24.09.2026', '11:00', "Bo'ka tumani"),
    ]),
    SayyorOrg("Issiqlik ta'minoti", Icons.local_fire_department_outlined, [
      SayyorVisit('15.07.2026', '15:00', "Yangiyo'l shahri"),
      SayyorVisit('13.08.2026', '10:00', 'Toshkent tumani, Keles shahri'),
      SayyorVisit('15.09.2026', '11:00', 'Ohangaron tumani'),
    ]),
    SayyorOrg('Transport', Icons.directions_bus_outlined, [
      SayyorVisit('Iyul 2026', '11:00', "Bo'stonliq tumani"),
      SayyorVisit('Avgust 2026', '11:00', 'Yuqori Chirchiq tumani'),
      SayyorVisit('Sentabr 2026', '11:00', '—'),
    ]),
    SayyorOrg("Iste'molchilar huquqlarini himoya qilish", Icons.verified_outlined, [
      SayyorVisit('24.07.2026', '10:00', "Bo'stonliq tumani"),
      SayyorVisit('13.08.2026', '10:00', 'Ohangaron shahri'),
      SayyorVisit('20.08.2026', '10:00', 'Qibray tumani'),
      SayyorVisit('20.08.2026', '15:00', 'Yuqori Chirchiq tumani'),
      SayyorVisit('16.09.2026', '15:00', 'Zangiota tumani'),
    ]),
    SayyorOrg('Sport', Icons.sports_soccer, [
      SayyorVisit('08.07.2026', '16:00', 'Ohangaron shahri, sport maktabi'),
      SayyorVisit('25.07.2026', '11:00', 'Olmaliq shahri, Ibn Sino MFY sport maktabi'),
      SayyorVisit('21.08.2026', '11:00', "O'rta Chirchiq tumani, Do'stlik MFY maktabi"),
      SayyorVisit('09.09.2026', '15:00', "Bo'ka tumani"),
      SayyorVisit('26.09.2026', '11:00', "Oqqo'rg'on tumani"),
    ]),
    SayyorOrg('Ijtimoiy himoya agentligi', Icons.volunteer_activism_outlined, [
      SayyorVisit('08.07.2026', '11:00', 'Ohangaron tumani'),
      SayyorVisit('28.07.2026', '11:00', 'Chinoz tumani'),
      SayyorVisit('08.08.2026', '11:00', 'Chirchiq shahri'),
      SayyorVisit('14.08.2026', '11:00', 'Yuqori Chirchiq tumani'),
      SayyorVisit('17.08.2026', '11:00', "O'rta Chirchiq tumani"),
      SayyorVisit('24.08.2026', '11:00', "Yangiyo'l shahri"),
    ]),
    SayyorOrg('Turizm boshqarmasi', Icons.travel_explore, [
      SayyorVisit('09.07.2026', '11:00', 'Ohangaron shahri'),
      SayyorVisit('25.07.2026', '11:00', 'Angren shahri'),
      SayyorVisit('15.09.2026', '11:00', 'Zangiota tumani'),
    ]),
    SayyorOrg('Prokuratura', Icons.gavel, [
      SayyorVisit('09.07.2026', '10:00', 'Bekobod tumani'),
      SayyorVisit('13.08.2026', '10:00', "Yangiyo'l tumani"),
      SayyorVisit('10.09.2026', '10:00', "O'rta Chirchiq tumani, Xonobod"),
    ]),
    SayyorOrg('Madaniyat', Icons.theater_comedy_outlined, [
      SayyorVisit('Iyul 2026', '11:00', 'Chirchiq shahri'),
      SayyorVisit('Iyul 2026', '11:00', 'Qibray tumani'),
      SayyorVisit('Avgust 2026', '11:00', 'Ohangaron tumani'),
      SayyorVisit('Avgust 2026', '11:00', "Yangiyo'l shahri"),
      SayyorVisit('Sentabr 2026', '11:00', 'Chinoz tumani'),
      SayyorVisit('Sentabr 2026', '11:00', "Bo'ka tumani"),
      SayyorVisit('Sentabr 2026', '11:00', "Bo'stonliq tumani"),
    ]),
    SayyorOrg('Moliya', Icons.payments_outlined, [
      SayyorVisit('23.07.2026', '10:00', "Bo'stonliq tumani"),
      SayyorVisit('20.08.2026', '10:00', 'Bekobod shahri'),
      SayyorVisit('10.09.2026', '10:00', 'Ohangaron shahri'),
    ]),
    SayyorOrg('Hokimiyat', Icons.apartment, [
      SayyorVisit('09.07.2026', '11:00', 'Quyi Chirchiq tumani, sport maktabi'),
      SayyorVisit('21.07.2026', '11:00', "Yangiyo'l shahri, Oqsoy MFY sport maktabi"),
      SayyorVisit('13.08.2026', '11:00', 'Tinchlik MFY, 1-son maktab'),
      SayyorVisit('10.09.2026', '11:00', 'Angren shahri, Mustaqillik MFY binosi'),
      SayyorVisit('22.09.2026', '11:00', "Yangiyo'l tumani"),
    ]),
    SayyorOrg('DSENM', Icons.health_and_safety_outlined, [
      SayyorVisit('23.07.2026', '10:00', '—'),
      SayyorVisit('20.08.2026', '11:00', 'Bekobod tumani'),
      SayyorVisit('10.09.2026', '11:00', "G'azalkent shahri"),
    ]),
    SayyorOrg("Sog'liqni saqlash", Icons.local_hospital_outlined, [
      SayyorVisit('17.07.2026', '11:00', 'Chinoz tumani'),
      SayyorVisit('31.07.2026', '11:00', 'Zangiota tumani'),
    ]),
  ];

  // ── Xizmatlar [sarlavha, tavsif] — offline AI bilimi ─────────────
  static const Map<Lang, List<List<String>>> xizmatlar = {
    Lang.uz: [
      ['Yozma murojaatlarni qabul qilish', "Ariza, shikoyat va takliflarni ro'yxatga olish"],
      ["Og'zaki qabulga yozish", 'Rahbariyat qabuliga navbatga yozilish'],
      ['Murojaat holatini tekshirish', "Ro'yxat raqami bo'yicha ma'lumot berish"],
      ['Yuridik maslahat', 'Fuqarolarga bepul huquqiy maslahat berish'],
      ["Davlat xizmatlariga yo'naltirish", "Tegishli idoralarga yo'naltirish va tushuntirish"],
      ['Ishonch telefoni', 'Telefon orqali murojaatlarni qabul qilish'],
    ],
    Lang.ru: [
      ['Приём письменных обращений', 'Регистрация заявлений, жалоб и предложений'],
      ['Запись на устный приём', 'Запись в очередь на приём к руководству'],
      ['Проверка статуса обращения', 'Информация по регистрационному номеру'],
      ['Юридическая консультация', 'Бесплатные правовые консультации гражданам'],
      ['Направление в госорганы', 'Направление в соответствующие ведомства и разъяснения'],
      ['Телефон доверия', 'Приём обращений по телефону'],
    ],
    Lang.en: [
      ['Written appeals intake', 'Registration of applications, complaints and proposals'],
      ['Booking an in-person reception', 'Queue registration for leadership reception'],
      ['Appeal status check', 'Information by registration number'],
      ['Legal advice', 'Free legal consultations for citizens'],
      ['Referral to state bodies', 'Referral to relevant agencies with guidance'],
      ['Helpline', 'Receiving appeals by phone'],
    ],
  };

  // ── FAQ [savol, javob] ───────────────────────────────────────────
  static const Map<Lang, List<List<String>>> faq = {
    Lang.uz: [
      ['Qabulga qanday yozilaman?', "Qabulxonaga shaxsan kelib, ishonch telefoni orqali yoki qabulxona xodimi yordamida navbatga yozilishingiz mumkin. O'zingiz bilan pasport yoki ID-karta olib keling."],
      ["Murojaatim qancha muddatda ko'rib chiqiladi?", "Murojaatlar qonunchilikka muvofiq 15 kun ichida, qo'shimcha o'rganish talab etilsa 1 oy ichida ko'rib chiqiladi."],
      ['Qanday hujjatlar kerak?', 'Shaxsni tasdiqlovchi hujjat (pasport yoki ID-karta) va yozma murojaat matni. Vakil orqali murojaatda ishonchnoma talab etiladi.'],
      ["Anonim murojaat qilsam bo'ladimi?", "Yo'q, anonim murojaatlar ko'rib chiqilmaydi. Murojaatda F.I.Sh. va aloqa ma'lumotlari ko'rsatilishi shart."],
      ['Murojaat holatini qanday bilaman?', "Ro'yxatga olishda berilgan raqam bo'yicha qabulxona telefoniga qo'ng'iroq qilib yoki shaxsan kelib bilishingiz mumkin."],
      ["Onlayn murojaat yuborsam bo'ladimi?", "Ha, murojaatni elektron shaklda ham yuborish mumkin. Batafsil ma'lumot uchun qabulxona xodimiga murojaat qiling."],
    ],
    Lang.ru: [
      ['Как записаться на приём?', 'Вы можете записаться лично в приёмной, по телефону доверия или с помощью сотрудника приёмной. Возьмите с собой паспорт или ID-карту.'],
      ['В какой срок рассматривается обращение?', 'Обращения рассматриваются в течение 15 дней, а при необходимости дополнительного изучения — в течение 1 месяца.'],
      ['Какие документы нужны?', 'Документ, удостоверяющий личность (паспорт или ID-карта), и текст письменного обращения. При обращении через представителя — доверенность.'],
      ['Можно ли обратиться анонимно?', 'Нет, анонимные обращения не рассматриваются. В обращении обязательно указываются Ф.И.О. и контактные данные.'],
      ['Как узнать статус обращения?', 'По номеру, выданному при регистрации, — позвонив в приёмную или обратившись лично.'],
      ['Можно ли отправить обращение онлайн?', 'Да, обращение можно направить и в электронной форме. За подробностями обратитесь к сотруднику приёмной.'],
    ],
    Lang.en: [
      ['How do I book an appointment?', 'You can register in person at the reception, via the helpline, or with the help of reception staff. Bring your passport or ID card.'],
      ['How long does a review take?', 'Appeals are reviewed within 15 days, or within 1 month if additional study is required.'],
      ['What documents are required?', 'An identity document (passport or ID card) and the written appeal text. A power of attorney is required when applying via a representative.'],
      ['Can I apply anonymously?', 'No, anonymous appeals are not considered. The appeal must include your full name and contact details.'],
      ['How do I check my appeal status?', 'Using the number issued at registration — by calling the reception or visiting in person.'],
      ['Can I submit an appeal online?', 'Yes, appeals can also be submitted electronically. Ask the reception staff for details.'],
    ],
  };

  // ── AI tayyor savollar ───────────────────────────────────────────
  static const Map<Lang, List<String>> chips = {
    Lang.uz: [
      'Qabulga qanday yozilaman?',
      'Qanday hujjatlar kerak?',
      "Murojaat qancha vaqtda ko'riladi?",
      'Qabul kunlari qachon?',
    ],
    Lang.ru: [
      'Как записаться на приём?',
      'Какие документы нужны?',
      'Сколько рассматривается обращение?',
      'Когда дни приёма?',
    ],
    Lang.en: [
      'How do I book an appointment?',
      'What documents are required?',
      'How long does a review take?',
      'When are reception days?',
    ],
  };
}
