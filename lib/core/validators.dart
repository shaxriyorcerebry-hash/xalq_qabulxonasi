/// Kirish/ro'yxat validatsiyalari.
class Validators {
  /// JSHSHIR (PINFL) demo tekshiruvi — 14 raqam + boshlang'ich belgisi 1-6 +
  /// barchasi bir xil emas.
  /// BACKEND: to'liq checksum + tug'ilgan sana/jins ajratish backend bilan
  /// ulanadi (TZ §3.1).
  static bool isValidPinfl(String v) {
    if (v.length != 14) return false;
    if (!RegExp(r'^\d{14}$').hasMatch(v)) return false;
    final first = int.parse(v[0]);
    if (first < 1 || first > 6) return false; // asr + jins belgisi
    if (RegExp(r'^(\d)\1{13}$').hasMatch(v)) return false; // hammasi bir xil emas
    return true;
  }

  /// Telefon — +998XXXXXXXXX (demo).
  static bool isValidPhone(String v) {
    final digits = v.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 9 && digits.length <= 12;
  }
}
