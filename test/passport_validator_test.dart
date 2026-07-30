// Passport seriyasi — format tekshiruvi va normalizatsiya (2026-07-30).

import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/core/validators.dart';

void main() {
  group('format', () {
    test('to\'g\'ri seriya qabul qilinadi', () {
      expect(Validators.isValidPassport('AA1234567'), isTrue);
      expect(Validators.isValidPassport('KA0000001'), isTrue);
    });

    test('noto\'g\'ri uzunlik va shakl rad etiladi', () {
      expect(Validators.isValidPassport('A1234567'), isFalse); // 1 harf
      expect(Validators.isValidPassport('AAA123456'), isFalse); // 3 harf
      expect(Validators.isValidPassport('AA123456'), isFalse); // 6 raqam
      expect(Validators.isValidPassport('AA12345678'), isFalse); // 8 raqam
      expect(Validators.isValidPassport('12345678901234'), isFalse); // eski JSHSHIR
      expect(Validators.isValidPassport(''), isFalse);
    });

    test('kichik harf o\'zi rad etiladi — avval normalizatsiya kerak', () {
      expect(Validators.isValidPassport('aa1234567'), isFalse);
      expect(Validators.isValidPassport(Validators.normalizePassport('aa1234567')), isTrue);
    });
  });

  group('normalizatsiya', () {
    test('bosh harfga o\'tkazadi va bo\'shliqni olib tashlaydi', () {
      expect(Validators.normalizePassport('  aa 123 45 67 '), 'AA1234567');
    });

    test('kirill harflari lotinga o\'giriladi', () {
      // «АА» (kirill) ekranda «AA» (lotin) bilan bir xil ko'rinadi — fuqaro
      // farqni sezmaydi, shuning uchun jimgina to'g'rilanadi.
      expect(Validators.normalizePassport('АА1234567'), 'AA1234567');
      expect(Validators.isValidPassport(Validators.normalizePassport('АА1234567')), isTrue);
    });

    test('kirill «Н» lotin «H» ga o\'giriladi (ko\'rinishi emas, kodi muhim)', () {
      expect(Validators.normalizePassport('НС1234567'), 'HC1234567');
    });

    test('allaqachon to\'g\'ri qiymat o\'zgarmaydi', () {
      expect(Validators.normalizePassport('AA1234567'), 'AA1234567');
    });
  });
}
