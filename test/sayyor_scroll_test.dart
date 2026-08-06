// «Sayyor qabul» ro'yxati — scroll qilganda bo'sh joy ko'rinmasligi.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:xalq_qabulxonasi/core/app_state.dart';
import 'package:xalq_qabulxonasi/core/content_store.dart';
import 'package:xalq_qabulxonasi/screens/info/info_pages.dart';
import 'package:xalq_qabulxonasi/widgets/animations.dart';

/// Ilgari har bir tashkilotga `40·i` ms kechikishli kirish animatsiyasi
/// berilardi. `ListView` elementni **faqat ekranga kirganda** quradi, ya'ni
/// kechikish hisoblagichi ham o'sha payt boshlanardi — fuqaro pastga scroll
/// qilganda kartalar o'rnida **bo'sh joy** ko'rar, ular sekin paydo bo'lardi.
///
/// Endi animatsiya faqat birinchi ekranga sig'adigan elementlarга qo'llanadi.
void main() {
  Widget wrap(Widget child) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: AppState()),
          ChangeNotifierProvider.value(value: ContentStore.instance),
        ],
        child: MaterialApp(home: child),
      );

  testWidgets('ro\'yxat oxiridagi tashkilot darhol chiziladi (kechikishsiz)', (tester) async {
    // Baland virtual ekran — ro'yxatning ko'p qismi bir vaqtda quriladi.
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap(const SayyorQabulScreen()));
    await tester.pump(); // birinchi kadr — hech qanday kechikish kutilmaydi

    // Ro'yxat boshidagi tashkilot ham, ancha pastdagisi ham darhol daraxtda.
    expect(find.text('Agrobank'), findsOneWidget);
    expect(find.text('Prokuratura'), findsOneWidget);

    // 8-tashkilot (`Prokuratura`) animatsiyaga o'ralmagan — ya'ni u paydo
    // bo'lishi uchun hech narsa kutmaydi.
    expect(
      find.ancestor(of: find.text('Prokuratura'), matching: find.byType(FadeSlideIn)),
      findsNothing,
    );

    // Birinchi tashkilot esa animatsiya bilan kiradi (effekt yo'qolmagan).
    expect(
      find.ancestor(of: find.text('Agrobank'), matching: find.byType(FadeSlideIn)),
      findsOneWidget,
    );

    // Qolgan kirish animatsiyalarining taymerlarini bo'shatamiz.
    await tester.pumpAndSettle();
  });

  testWidgets('animatsiya bir ekranlik element bilan cheklangan', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap(const SayyorQabulScreen()));
    await tester.pump();

    // 6 ta tashkilot (bo'lim sarlavhasi olib tashlangan). Ro'yxat 17 ta
    // bo'lsa ham qolganlariga taymer qo'yilmaydi.
    expect(find.byType(FadeSlideIn), findsNWidgets(6));

    await tester.pumpAndSettle();
  });
}
