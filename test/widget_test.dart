// Xalq qabulxonasi — asosiy smoke test.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:xalq_qabulxonasi/core/app_state.dart';
import 'package:xalq_qabulxonasi/main.dart';
import 'package:xalq_qabulxonasi/splash/splash_screen.dart';

void main() {
  testWidgets('Splash -> Login -> shell oqimi ishlaydi', (tester) async {
    // Kattaroq virtual ekran — login formasi to'liq sig'ishi uchun.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const XalqQabulxonasiApp(),
      ),
    );

    // Avval splash ko'rinadi. Medal matni (`XALQ`/`QABULXONASI`) `CustomPainter`
    // bilan chiziladi — `Text` widget emas, shuning uchun tur bo'yicha tekshiramiz.
    expect(find.byType(SplashScreen), findsOneWidget);

    // Splash tugashini kutamiz (repeat animatsiyalar borligi uchun
    // pumpAndSettle emas, fikslangan pump'lar bilan).
    await tester.pump(const Duration(milliseconds: 3600)); // _main (3400ms) tugaydi
    await tester.pump(const Duration(milliseconds: 700)); // _hold (500ms) → _exit boshlanadi
    await tester.pump(const Duration(milliseconds: 700)); // _exit (520ms) → onDone
    await tester.pump(const Duration(milliseconds: 500)); // AnimatedSwitcher
    await tester.pump(const Duration(milliseconds: 700)); // login kirish animatsiyalari

    // Login sahifasida "Davom etish" tugmasi va PINFL maydoni bo'lishi kerak.
    expect(find.text('Davom etish'), findsOneWidget);
    expect(find.text('PINFL (JSHSHIR)'), findsOneWidget);

    // Mehmon sifatida kirsak — shell (dashboard + kreativ bottom bar) chiqadi.
    await tester.tap(find.text('Mehmon sifatida davom etish'));
    await tester.pump(); // login() -> setState
    await tester.pump(const Duration(milliseconds: 500)); // AnimatedSwitcher
    await tester.pump(const Duration(milliseconds: 900)); // dashboard stagger

    // Bottom bar 4 tab yorlig'i.
    expect(find.text('Asosiy'), findsWidgets);
    expect(find.text('Navbat olish'), findsWidgets);
    expect(find.text('Navbat holati'), findsWidgets);
    expect(find.text('AI suhbat'), findsWidgets);
    // Dashboard'da "Tezkor amallar" bo'limi ko'rinadi.
    expect(find.text('Tezkor amallar'), findsOneWidget);
  });
}
