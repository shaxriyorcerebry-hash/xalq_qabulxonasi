// Hokim qabuli navbat oynasi — shaxsiy qabul jadvalidan olinadi.

import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/core/l10n.dart';
import 'package:xalq_qabulxonasi/core/reception_window.dart';
import 'package:xalq_qabulxonasi/data/content_models.dart';

/// Prod javobidan olingan shakl (`GET /kiosk/info/reception-schedule`).
ReceptionSchedule buildSchedule() => ReceptionSchedule.fromJson({
      'intro': {'uz': 'Qabul jadvali'},
      'note': {'uz': ''},
      'officials': [
        {
          'full_name': {'uz': 'Mirzayev Zoyir Toirovich'},
          'position': {'uz': 'Toshkent viloyati hokimi'},
          'reception_day': {'uz': 'Har haftaning chorshanba kuni', 'ru': 'Каждую среду'},
          'time': '10:00 – 14:00',
          'phone': '',
        },
        {
          'full_name': {'uz': "Birinchi o'rinbosar"},
          'position': {
            'uz': "Viloyat hokimining moliya-iqtisod masalalari bo'yicha birinchi o'rinbosari"
          },
          'reception_day': {'uz': 'Har haftaning seshanba kuni'},
          'time': '14:00 – 16:00',
          'phone': '',
        },
      ],
    });

void main() {
  group('viloyat hokimini topish', () {
    test('o\'rinbosar emas, hokimning o\'zi tanlanadi', () {
      final o = ReceptionWindow.officialFor(buildSchedule(), 'hokim');

      expect(o, isNotNull);
      expect(o!.position[Lang.uz], 'Toshkent viloyati hokimi');
    });

    test('«hokimining … o\'rinbosari» hokim deb hisoblanmaydi', () {
      // ⚠️ «hokimining» ichida «hokimi» bor — faqat shu tekshiruv yetarli emas.
      final s = ReceptionSchedule.fromJson({
        'officials': [
          {
            'position': {'uz': "Viloyat hokimining qurilish bo'yicha o'rinbosari"},
            'reception_day': {'uz': 'Har haftaning seshanba kuni'},
            'time': '10:00 – 12:00',
          },
          {
            'position': {'uz': 'Toshkent viloyati hokimi'},
            'reception_day': {'uz': 'Har haftaning chorshanba kuni'},
            'time': '10:00 – 14:00',
          },
        ],
      });

      expect(ReceptionWindow.officialFor(s, 'hokim')!.position[Lang.uz], 'Toshkent viloyati hokimi');
    });

    test('jadval bo\'sh bo\'lsa null', () {
      expect(ReceptionWindow.officialFor(null, 'hokim'), isNull);
      expect(ReceptionWindow.officialFor(ReceptionSchedule.fromJson({'officials': []}), 'hokim'), isNull);
    });
  });

  group('Prezident Xalq qabulxonasi', () {
    test('jadvalda yozuvi yo\'q — cheklov qo\'llanmaydi (doim ochiq)', () {
      // Hozirgi jonli jadvalda faqat hokim va o'rinbosarlari bor.
      expect(ReceptionWindow.officialFor(buildSchedule(), 'prezident'), isNull);
      expect(ReceptionWindow.forTarget(buildSchedule(), 'prezident', Lang.uz), isNull);
    });

    test('DevOps jadvalga qo\'shsa — hokim kabi oyna bo\'yicha ishlaydi', () {
      final s = ReceptionSchedule.fromJson({
        'officials': [
          {
            'position': {'uz': 'Toshkent viloyati hokimi'},
            'reception_day': {'uz': 'Har haftaning chorshanba kuni'},
            'time': '10:00 – 14:00',
          },
          {
            'position': {'uz': "Prezident Xalq qabulxonasi mas'uli"},
            'reception_day': {'uz': 'Har haftaning dushanba kuni'},
            'time': '09:00 – 13:00',
          },
        ],
      });

      final w = ReceptionWindow.forTarget(s, 'prezident', Lang.uz)!;

      expect(w.weekday, DateTime.monday);
      expect(w.startMinute, 9 * 60);
      expect(w.endMinute, 13 * 60);
      // Hokim oynasi buzilmaydi.
      expect(ReceptionWindow.forTarget(s, 'hokim', Lang.uz)!.weekday, DateTime.wednesday);
    });

    test('hokim yozuvi bo\'lmasa ham prezident yozuvi hokimga berilmaydi', () {
      // Zaxira qoida noto'g'ri oyna cheklovini keltirib chiqarmasligi kerak.
      final s = ReceptionSchedule.fromJson({
        'officials': [
          {
            'position': {'uz': "Prezident Xalq qabulxonasi mas'uli"},
            'reception_day': {'uz': 'Har haftaning dushanba kuni'},
            'time': '09:00 – 13:00',
          },
        ],
      });

      expect(ReceptionWindow.officialFor(s, 'hokim'), isNull);
      expect(ReceptionWindow.forTarget(s, 'hokim', Lang.uz), isNull);
    });
  });

  group('oyna parse qilinishi', () {
    test('chorshanba 10:00 – 14:00', () {
      final w = ReceptionWindow.forTarget(buildSchedule(), 'hokim', Lang.uz)!;

      expect(w.weekday, DateTime.wednesday);
      expect(w.startMinute, 10 * 60);
      expect(w.endMinute, 14 * 60);
      expect(w.dayLabel, 'Har haftaning chorshanba kuni');
      expect(w.timeLabel, '10:00 – 14:00');
    });

    test('bir xonali soat ham o\'qiladi (9:00 – 11:00)', () {
      final s = ReceptionSchedule.fromJson({
        'officials': [
          {
            'position': {'uz': 'Toshkent viloyati hokimi'},
            'reception_day': {'uz': 'Har haftaning juma kuni'},
            'time': '9:00 – 11:00',
          },
        ],
      });
      final w = ReceptionWindow.forTarget(s, 'hokim', Lang.uz)!;

      expect(w.weekday, DateTime.friday);
      expect(w.startMinute, 9 * 60);
    });

    test('«seshanba» «shanba» bilan chalkashmaydi', () {
      final s = ReceptionSchedule.fromJson({
        'officials': [
          {
            'position': {'uz': 'Toshkent viloyati hokimi'},
            'reception_day': {'uz': 'Har haftaning seshanba kuni'},
            'time': '10:00 – 12:00',
          },
        ],
      });

      expect(ReceptionWindow.forTarget(s, 'hokim', Lang.uz)!.weekday, DateTime.tuesday);
    });

    test('vaqt yoki kun o\'qilmasa null — cheklov qo\'llanmaydi', () {
      final s = ReceptionSchedule.fromJson({
        'officials': [
          {
            'position': {'uz': 'Toshkent viloyati hokimi'},
            'reception_day': {'uz': 'Kelishuv asosida'},
            'time': 'kun bo\'yi',
          },
        ],
      });

      expect(ReceptionWindow.forTarget(s, 'hokim', Lang.uz), isNull);
    });
  });

  group('ochiq / yopiq', () {
    final w = ReceptionWindow.forTarget(buildSchedule(), 'hokim', Lang.uz)!;

    // Taqvim: 2026-07-27 dushanba · 07-28 seshanba · 07-29 **chorshanba**
    // · 07-30 payshanba · keyingi chorshanba — 2026-08-05.
    test('chorshanba 11:00 — ochiq', () {
      expect(w.isOpenAt(DateTime(2026, 7, 29, 11, 0)), isTrue);
    });

    test('chorshanba 09:59 — hali yopiq', () {
      expect(w.isOpenAt(DateTime(2026, 7, 29, 9, 59)), isFalse);
    });

    test('chorshanba 14:00 — endi yopiq (chegara kirmaydi)', () {
      expect(w.isOpenAt(DateTime(2026, 7, 29, 14, 0)), isFalse);
    });

    test('seshanba 11:00 — boshqa kun, yopiq', () {
      expect(w.isOpenAt(DateTime(2026, 7, 28, 11, 0)), isFalse);
    });
  });

  group('keyingi qabul', () {
    final w = ReceptionWindow.forTarget(buildSchedule(), 'hokim', Lang.uz)!;

    test('shu kuni, boshlanishidan oldin — bugun', () {
      final next = w.nextOpening(DateTime(2026, 7, 29, 8, 0));

      expect(next, DateTime(2026, 7, 29, 10, 0));
    });

    test('shu kuni, tugagandan keyin — keyingi hafta', () {
      final next = w.nextOpening(DateTime(2026, 7, 29, 15, 0));

      expect(next, DateTime(2026, 8, 5, 10, 0));
    });

    test('kun o\'tib ketgan (payshanba) — keyingi chorshanba', () {
      final next = w.nextOpening(DateTime(2026, 7, 30, 9, 0));

      expect(next, DateTime(2026, 8, 5, 10, 0));
    });

    test('kun hali kelmagan (dushanba) — shu haftadagi chorshanba', () {
      final next = w.nextOpening(DateTime(2026, 7, 27, 9, 0));

      expect(next, DateTime(2026, 7, 29, 10, 0));
    });
  });
}
