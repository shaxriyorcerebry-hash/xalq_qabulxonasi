// Xalq qabulxonasi — asosiy smoke test.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:xalq_qabulxonasi/core/app_state.dart';
import 'package:xalq_qabulxonasi/core/content_store.dart';
import 'package:xalq_qabulxonasi/main.dart';
import 'package:xalq_qabulxonasi/splash/splash_screen.dart';

void main() {
  testWidgets('Splash -> Login -> shell oqimi ishlaydi', (tester) async {
    // Kattaroq virtual ekran — login formasi to'liq sig'ishi uchun.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppState();

    // Provider daraxti `main.dart` dagi bilan bir xil bo'lishi kerak:
    // navbat ekrani kontent do'konidan hokim qabuli jadvalini o'qiydi.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: app),
          ChangeNotifierProvider.value(value: ContentStore.instance),
        ],
        child: const XalqQabulxonasiApp(),
      ),
    );

    // Avval splash ko'rinadi. Medal matni (`XALQ`/`QABULXONASI`) `CustomPainter`
    // bilan chiziladi — `Text` widget emas, shuning uchun tur bo'yicha tekshiramiz.
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-background-image')), findsOneWidget);
    expect(find.byKey(const ValueKey('splash-blue-overlay')), findsOneWidget);
    expect(
      tester.widget<Opacity>(find.byKey(const ValueKey('splash-background-image-opacity'))).opacity,
      0.5,
    );

    // Splash tugashini kutamiz (repeat animatsiyalar borligi uchun
    // pumpAndSettle emas, fikslangan pump'lar bilan).
    await tester.pump(const Duration(milliseconds: 3600)); // _main (3400ms) tugaydi
    await tester.pump(const Duration(milliseconds: 700)); // _hold (500ms) → _exit boshlanadi
    await tester.pump(const Duration(milliseconds: 700)); // _exit (520ms) → onDone
    await tester.pump(const Duration(milliseconds: 500)); // AnimatedSwitcher
    await tester.pump(const Duration(milliseconds: 700)); // login kirish animatsiyalari

    // Login sahifasida "Davom etish" tugmasi va PINFL maydoni bo'lishi kerak.
    expect(find.text('Davom etish'), findsOneWidget);
    // Identifikator 2026-07-30 dan JSHSHIR emas, passport seriyasi.
    expect(find.text('Passport seriyasi'), findsOneWidget);
    expect(find.text('PINFL (JSHSHIR)'), findsNothing);

    // Mehmon rejimi olib tashlangan — login ekranida bunday tugma yo'q.
    expect(find.text('Mehmon sifatida davom etish'), findsNothing);

    // Tizimga kirgan holatga o'tkazamiz (serverga chiqmasdan) — shell ochilishi
    // kerak: dashboard + kreativ bottom bar.
    app.login(passport: 'AA1234567', name: 'Test Fuqaro', token: 'test-token');
    await tester.pump(); // notifyListeners -> rebuild
    await tester.pump(const Duration(milliseconds: 500)); // AnimatedSwitcher
    await tester.pump(const Duration(milliseconds: 900)); // dashboard stagger

    // Bottom bar 3 tab yorlig'i: Asosiy · Navbat holati · AI suhbat.
    // (Online «navbat olish» chek berish oqimi 2026-08-04 da olib tashlandi;
    // «Navbat holati» jonli tablo + ogohlantirish sifatida qoladi.)
    expect(find.text('Asosiy'), findsWidgets);
    expect(find.text('Navbat holati'), findsWidgets);
    expect(find.text('AI suhbat'), findsWidgets);
    // Chek berish tabi endi yo'q.
    expect(find.text('Navbat olish'), findsNothing);
    expect(find.byKey(const ValueKey('main-tabs-pattern')), findsOneWidget);
    // ⚡ Shaffoflik `Opacity` widget'i orqali emas, `Image.opacity` orqali
    // beriladi: birinchisi har kadrda offscreen qatlam (saveLayer) ochardi.
    expect(
      tester.widget<Image>(find.byKey(const ValueKey('main-tabs-pattern'))).opacity?.value,
      0.1,
    );
    // Dashboard'dagi amallar sarlavhasiz, bevosita kartalar bilan boshlanadi.
    expect(find.text('Tezkor amallar'), findsNothing);
  });
}
