import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/core/json_x.dart';
import 'package:xalq_qabulxonasi/models/models.dart';

/// Regressiya: server sonli maydonni `double` (`3.0`/`12.5`), bool maydonni
/// `1`/`0` yoki `"true"` ko'rinishida yuborsa ham parsing **xato otmasligi**
/// kerak. Ilgari to'g'ridan-to'g'ri `as int`/`as bool` cast
/// `type 'double' is not a subtype of int` bilan butun ekranni yiqitardi.
void main() {
  group('asInt', () {
    test('int, double, matn va null ni boshqaradi', () {
      expect(asInt(3), 3);
      expect(asInt(3.0), 3);
      expect(asInt(12.5), 12); // JSON o'nli son — xato bermay kesiladi
      expect(asInt('7'), 7);
      expect(asInt(null), isNull);
      expect(asInt('salom'), isNull);
    });
  });

  group('asBool', () {
    test('bool, 1/0, matn variantlarini boshqaradi', () {
      expect(asBool(true), true);
      expect(asBool(false), false);
      expect(asBool(1), true);
      expect(asBool(0), false);
      expect(asBool('true'), true);
      expect(asBool('1'), true);
      expect(asBool(null), false);
      expect(asBool(null, fallback: true), true);
    });
  });

  test('Direction.fromJson — id/sort_order double, issues aralash', () {
    final d = Direction.fromJson({
      'id': 5.0, // double keldi
      'name_uz': 'Kommunal',
      'sort_order': 2.0,
      'issues': [
        {'id': 10.0, 'name_uz': 'Suv', 'sort_order': 1.0},
        {'id': 11, 'name_uz': 'Gaz'},
      ],
    });
    expect(d.id, 5);
    expect(d.sortOrder, 2);
    expect(d.issues.length, 2);
    // sort_order bo'yicha saralanadi; ikkala id ham to'g'ri parslangan.
    expect(d.issues.map((i) => i.id).toSet(), {10, 11});
  });

  test('Ticket.fromCreate — position/estimated_wait double bo\'lsa ham', () {
    final t = Ticket.fromCreate(
      {
        'ticket_number': 'H-001',
        'position': 3.0,
        'estimated_wait_minutes': 12.0,
        'room_number': '102',
        'status': 'issued',
      },
      directionName: 'Kommunal',
    );
    expect(t.position, 3);
    expect(t.estimatedWaitMinutes, 12);
    expect(t.number, 'H-001');
  });

  test('ReceptionPoint.fromJson — id yo\'q bo\'lsa crash emas', () {
    final p = ReceptionPoint.fromJson({'name_uz': 'Test'});
    expect(p.id, 0); // fallback, xato otmaydi
    expect(p.nameUz, 'Test');
  });

  test('QueueEntry.fromJson — position double', () {
    final e = QueueEntry.fromJson({'ticket_number': 'H-9', 'position': 4.0}, calling: false);
    expect(e.position, 4);
  });
}
