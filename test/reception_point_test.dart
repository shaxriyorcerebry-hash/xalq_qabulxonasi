import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/models/models.dart';

/// `ReceptionPoint.selectable` — **onlayn ariza** formasida **Prezident Xalq
/// qabulxonasi** ko'rinmasligi kerak (2026-07-30 qarori).
///
/// ⚠️ Navbat olishga taalluqli emas — u yerda ikkala manzil ham bor.
void main() {
  const hokim = ReceptionPoint(
    id: 2,
    nameUz: 'Hokim qabuli',
    nameRu: 'Приём хокима',
    roomNumber: '102',
    ticketPrefix: 'H',
    receptionTarget: 'hokim',
  );
  const prezident = ReceptionPoint(
    id: 1,
    nameUz: 'Prezident Xalq qabulxonasi',
    nameRu: 'Народная приёмная Президента',
    roomNumber: '101',
    ticketPrefix: 'P',
    receptionTarget: 'prezident',
  );

  test('prezident manzili tanlovdan chiqariladi', () {
    final res = ReceptionPoint.selectable([prezident, hokim]);

    expect(res.length, 1);
    expect(res.single.target, 'hokim');
  });

  test('reception_target bo\'lmasa prefiksdan aniqlanadi (P → prezident)', () {
    // Backend `reception_target` bermagan eski javob shakli.
    const pNoTarget = ReceptionPoint(id: 1, nameUz: 'P', nameRu: 'P', ticketPrefix: 'P');
    const hNoTarget = ReceptionPoint(id: 2, nameUz: 'H', nameRu: 'H', ticketPrefix: 'H');

    final res = ReceptionPoint.selectable([pNoTarget, hNoTarget]);

    expect(res.length, 1);
    expect(res.single.id, 2);
  });

  test('hammasi prezident bo\'lsa ro\'yxat bo\'shab qolmaydi', () {
    // Zaxira qoida: bo'sh tanlov ekranni umuman ishlamaydigan qilib qo'yadi.
    final res = ReceptionPoint.selectable([prezident]);

    expect(res.length, 1);
    expect(res.single.id, 1);
  });

  test('faqat hokim bo\'lsa ro\'yxat o\'zgarmaydi', () {
    final res = ReceptionPoint.selectable([hokim]);

    expect(res, [hokim]);
  });
}
