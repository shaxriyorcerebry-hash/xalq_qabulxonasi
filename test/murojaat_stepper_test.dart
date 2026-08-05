import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/core/l10n.dart';
import 'package:xalq_qabulxonasi/models/models.dart';

/// Ariza yo'li (stepper) uchun backend maydonlari (2026-08-04):
/// `awaiting_confirmation`, `resolution_reason`, `queue_ticket`, `/history`.
Murojaat _parse(Map<String, dynamic> extra) => Murojaat.fromApi({
      'id': 1,
      'number': 'XQ-2026-000123',
      'title': 'Test',
      'body': 'Body',
      'status': 'IN_PROGRESS',
      'created_at': '2026-08-04T10:00:00+05:00',
      ...extra,
    });

void main() {
  test('awaitingConfirm — backend awaiting_confirmation ustun (deadline holati)', () {
    // Status IN_PROGRESS (COMPLETED emas), lekin deadline o'tgan → backend true.
    final m = _parse({'awaiting_confirmation': true, 'resolution_reason': 'deadline'});
    expect(m.awaitingConfirm, isTrue);
    expect(m.resolutionReason, 'deadline');
  });

  test('awaitingConfirm — backend false bo\'lsa ko\'rsatilmaydi', () {
    final m = _parse({'status': 'COMPLETED', 'awaiting_confirmation': false});
    expect(m.awaitingConfirm, isFalse); // API false — status COMPLETED bo'lsa ham
  });

  test('awaitingConfirm — eski javob (maydon yo\'q) → statusdan hisoblanadi', () {
    expect(_parse({'status': 'COMPLETED'}).awaitingConfirm, isTrue);
    expect(_parse({'status': 'IN_PROGRESS'}).awaitingConfirm, isFalse);
  });

  test('queue_ticket parslash', () {
    final m = _parse({
      'queue_ticket': {'ticket_number': 'H-004', 'room_number': '102', 'status': 'called'}
    });
    expect(m.queueTicket, isNotNull);
    expect(m.queueTicket!.number, 'H-004');
    expect(m.queueTicket!.room, '102');
    expect(m.queueTicket!.status, TicketStatus.called);
  });

  test('queue_ticket yo\'q bo\'lsa null', () {
    expect(_parse({}).queueTicket, isNull);
  });

  test('StatusEvent.fromApi — FORWARDED bandidan tashkilot nomi olinadi', () {
    final e = StatusEvent.fromApi({
      'status': 'FORWARDED',
      'at': '2026-08-04T12:00:00+05:00',
      'actor_type': 'employee',
      'organization': {'id': 88, 'name': 'Elektr tarmoqlari'},
    });
    expect(e.status, MurojaatStatus.yonaltirildi);
    expect(e.note?[Lang.uz], 'Elektr tarmoqlari');
  });

  test('StatusEvent.fromApi — organization yo\'q bo\'lsa note null', () {
    final e = StatusEvent.fromApi({'status': 'IN_PROGRESS', 'at': '2026-08-04T11:00:00+05:00'});
    expect(e.status, MurojaatStatus.jarayonda);
    expect(e.note, isNull);
  });
}
