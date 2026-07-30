import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/core/l10n.dart';
import 'package:xalq_qabulxonasi/models/models.dart';

/// `Murojaat.fromApi` backend (TZ §11) javob shaklini to'g'ri o'qishini tekshiradi —
/// ayniqsa `category`/`organization` **ichki obyekt** (`{id, name}`) holatini.
void main() {
  test('GET /applications ro\'yxat elementi (nested category)', () {
    final j = {
      'id': 55021,
      'number': 'XQ-2026-000123',
      'title': "Ko'chada yoritish yo'q",
      'status': 'IN_PROGRESS',
      'status_label': 'Jarayonda',
      'priority': 'normal',
      'category': {'id': 12, 'name': 'Kommunal — yoritish'},
      'is_overdue': false,
      'created_at': '2026-07-18T10:00:00+05:00',
      'deadline': '2026-07-25T10:00:00+05:00',
    };

    final m = Murojaat.fromApi(j);
    expect(m.id, '55021');
    expect(m.number, 'XQ-2026-000123');
    expect(m.status, MurojaatStatus.jarayonda);
    expect(m.priority, MurojaatPriority.normal);
    // Eng muhim: ichki obyektdan nom olindi (butun map stringlanmadi).
    expect(m.category[Lang.uz], 'Kommunal — yoritish');
    expect(m.deadline, isNotNull);
  });

  test('GET /applications/{id} to\'liq (nested organization + response)', () {
    final j = {
      'id': 55021,
      'number': 'XQ-2026-000123',
      'status': 'COMPLETED',
      'title': "Ko'chada yoritish yo'q",
      'body': 'Matn…',
      'category': {'id': 12, 'name': 'Kommunal — yoritish'},
      'organization': {'id': 88, 'name': 'Elektr tarmoqlari — Yunusobod'},
      'response_text': 'Chiroqlar almashtirildi.',
      'reopen_count': 1,
      'rating': null,
      'created_at': '2026-07-18T10:00:00+05:00',
      'deadline': '2026-07-25T10:00:00+05:00',
    };

    final m = Murojaat.fromApi(j);
    expect(m.status, MurojaatStatus.bajarildi);
    expect(m.direction[Lang.uz], 'Elektr tarmoqlari — Yunusobod');
    expect(m.category[Lang.uz], 'Kommunal — yoritish');
    expect(m.response?[Lang.uz], 'Chiroqlar almashtirildi.');
    expect(m.reopenCount, 1);
    expect(m.rating, isNull);
  });

  test('eski tekis shakl (category_name) ham ishlaydi', () {
    final m = Murojaat.fromApi({
      'id': 1,
      'number': 'XQ-2026-000001',
      'status': 'NEW',
      'category_name': 'Suv ta\'minoti',
      'organization_name': 'Suvoqova',
      'created_at': '2026-07-18T10:00:00+05:00',
    });
    expect(m.category[Lang.uz], 'Suv ta\'minoti');
    expect(m.direction[Lang.uz], 'Suvoqova');
    expect(m.status, MurojaatStatus.yangi);
  });

  // Backend 2026-07-28 dan `direction`/`issue` ni ko'p tilli obyekt qilib
  // qaytaradi: `{id, name, name_uz, name_ru}`.
  test('yangi shakl: direction + issue obyektlari, ko\'p tilli', () {
    final m = Murojaat.fromApi({
      'id': 7,
      'number': 'XQ-2026-000007',
      'status': 'UNASSIGNED',
      'created_at': '2026-07-28T14:09:15Z',
      'reception_target': 'hokim',
      'direction': {
        'id': 7,
        'name': 'Ijtimoiy himoya',
        'name_uz': 'Ijtimoiy himoya',
        'name_ru': 'Социальная защита',
      },
      'issue': {'id': 21, 'name': 'Nafaqa', 'name_uz': 'Nafaqa', 'name_ru': 'Пенсия'},
    });

    expect(m.receptionTarget, 'hokim');
    expect(m.direction[Lang.uz], 'Ijtimoiy himoya');
    expect(m.direction[Lang.ru], 'Социальная защита');
    // Tarjima berilmagan til o'zbekchaga tushadi.
    expect(m.direction[Lang.en], 'Ijtimoiy himoya');
    expect(m.issue[Lang.ru], 'Пенсия');
  });

  test('«Boshqa masala» → issue: null, qator ko\'rsatilmaydi', () {
    final m = Murojaat.fromApi({
      'id': 8,
      'number': 'XQ-2026-000008',
      'status': 'NEW',
      'created_at': '2026-07-28T14:09:15Z',
      'direction': {'id': 3, 'name': 'Yer resurslari'},
      'issue': null,
    });

    expect(m.direction[Lang.uz], 'Yer resurslari');
    expect(m.issue, isEmpty);
  });

  test('attachments — file_url (DB kaliti) o\'qiladi', () {
    final m = Murojaat.fromApi({
      'id': 9,
      'number': 'XQ-2026-000009',
      'status': 'NEW',
      'created_at': '2026-07-28T14:09:15Z',
      'attachments': [
        {'id': 'att_1', 'file_url': 'https://example.uz/lamp.jpg', 'mime': 'image/jpeg'},
      ],
    });

    expect(m.attachments, hasLength(1));
    expect(m.attachments.first.url, 'https://example.uz/lamp.jpg');
    expect(m.attachments.first.isImage, isTrue);
  });
}
