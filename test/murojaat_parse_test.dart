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
    expect(m.directionName, 'Elektr tarmoqlari — Yunusobod');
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
    expect(m.directionName, 'Suvoqova');
    expect(m.status, MurojaatStatus.yangi);
  });
}
