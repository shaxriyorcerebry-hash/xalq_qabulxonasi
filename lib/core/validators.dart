import 'package:flutter/services.dart';

/// Kirish/ro'yxat validatsiyalari.
class Validators {
  /// Passport seriyasi — **faqat format**: 2 harf + 7 raqam (`AA1234567`).
  ///
  /// ⚠️ Haqiqiyligi **serverda** tekshiriladi (`POST /auth/passport/validate`).
  /// Ilova tomonida faqat format — server bilan ziddiyat chiqmasligi uchun
  /// (JSHSHIR davrida lokal taxminiy qoidalar server bilan mos kelmay,
  /// haqiqiy hujjatni rad etib qo'yardi).
  static bool isValidPassport(String v) => RegExp(r'^[A-Z]{2}\d{7}$').hasMatch(v);

  /// Kiritilgan qiymatni server kutadigan ko'rinishga keltiradi: bo'shliqlarni
  /// olib tashlaydi, bosh harfga o'tkazadi va **kirill** `АВЕКМНОРСТУХ`
  /// harflarini lotinga o'giradi.
  ///
  /// Kirill/lotin farqi ekranda **ko'rinmaydi** (`А` va `A` bir xil chiziladi),
  /// shuning uchun bu tuzatilmasa fuqaro nega xato chiqayotganini tushunmaydi.
  static String normalizePassport(String v) {
    const cyrToLat = {
      'А': 'A', 'В': 'B', 'Е': 'E', 'К': 'K', 'М': 'M', 'Н': 'H',
      'О': 'O', 'Р': 'P', 'С': 'C', 'Т': 'T', 'У': 'Y', 'Х': 'X',
    };
    final buf = StringBuffer();
    for (final ch in v.trim().toUpperCase().replaceAll(RegExp(r'\s'), '').split('')) {
      buf.write(cyrToLat[ch] ?? ch);
    }
    return buf.toString();
  }

  /// Telefon — +998XXXXXXXXX (demo).
  static bool isValidPhone(String v) {
    final digits = v.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 9 && digits.length <= 12;
  }
}

/// Yozilayotgan matnni **bosh harf**ga o'tkazadi va kirill harflarini
/// lotinga o'giradi — passport seriyasi maydoni uchun.
///
/// Fuqaro `aa1234567` yoki kirill `АА1234567` deb yozsa ham server kutgan
/// `AA1234567` chiqadi; ekranda ham darhol to'g'ri ko'rinadi.
class UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = Validators.normalizePassport(newValue.text);
    if (text == newValue.text) return newValue;
    return TextEditingValue(
      text: text,
      // Uzunlik o'zgarmaydi (faqat belgi almashadi), shuning uchun kursor
      // joyida qoladi — foydalanuvchi yozayotganda sakramaydi.
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}
