// Xalq qabulxonasi — asosiy smoke test.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:xalq_qabulxonasi/core/app_state.dart';
import 'package:xalq_qabulxonasi/main.dart';

void main() {
  testWidgets('Login ochiladi va kirishdan keyin shell chiqadi', (tester) async {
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

    // Login sahifasida "Kirish" tugmasi va PINFL maydoni bo'lishi kerak.
    expect(find.text('Kirish'), findsOneWidget);
    expect(find.text('PINFL (JSHSHIR)'), findsOneWidget);

    // Mehmon sifatida kirsak — bottom nav paydo bo'ladi.
    // (Shell'da cheksiz "live" animatsiyalar bor, shuning uchun
    // pumpAndSettle emas, fikslangan frame'lar bilan kutamiz.)
    await tester.tap(find.text('Mehmon sifatida davom etish'));
    await tester.pump(); // login() -> setState
    await tester.pump(const Duration(milliseconds: 400)); // AnimatedSwitcher

    expect(find.byType(NavigationBar), findsOneWidget);
    // 5 ta bottom tab.
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });
}
