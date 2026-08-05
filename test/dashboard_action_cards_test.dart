import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:xalq_qabulxonasi/core/app_state.dart';
import 'package:xalq_qabulxonasi/core/theme.dart';
import 'package:xalq_qabulxonasi/screens/home/dashboard_screen.dart';

void main() {
  testWidgets('dashboard action cards use the colorful reference design', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppState();
    app.login(passport: 'AA1234567', name: 'Test Fuqaro', token: 'test-token');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            extendBody: true,
            appBar: AppBar(toolbarHeight: 64),
            body: DashboardScreen(onGoToTab: (_) {}),
            bottomNavigationBar: const SizedBox(
              key: ValueKey('test-bottom-bar'),
              height: 90,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));

    const murojaatKey = ValueKey('dashboard-action-murojaatlarim');
    const arizaKey = ValueKey('dashboard-action-ariza');
    final murojaatFinder = find.byKey(murojaatKey);
    final arizaFinder = find.byKey(arizaKey);

    expect(murojaatFinder, findsOneWidget);
    expect(arizaFinder, findsOneWidget);
    expect(find.text('Tezkor amallar'), findsNothing);
    expect(find.byKey(const ValueKey('dashboard-profile-pin')), findsNothing);
    expect(find.byKey(const ValueKey('dashboard-profile-card')), findsNothing);
    expect(tester.getSize(murojaatFinder).height, 126);
    expect(tester.getSize(arizaFinder).height, 126);

    void expectCardStyle(Finder card, String label, Color expectedColor) {
      final ink = tester.widget<Ink>(
        find.descendant(of: card, matching: find.byType(Ink)),
      );
      final decoration = ink.decoration! as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors.first, expectedColor);
      expect(decoration.borderRadius, BorderRadius.circular(24));

      final text = tester.widget<Text>(
        find.descendant(of: card, matching: find.text(label)),
      );
      expect(text.style?.color, Colors.white);
      expect(text.style?.fontWeight, FontWeight.w800);
    }

    expectCardStyle(
      murojaatFinder,
      'Arizalarni ko‘rish',
      const Color(0xFF00A96B),
    );
    expectCardStyle(arizaFinder, 'Ariza yuborish', const Color(0xFF5B3DF5));

    final infoFinder = find.byKey(const ValueKey('dashboard-info-qabul'));
    expect(infoFinder, findsOneWidget);
    final infoCard = tester
        .widgetList<Container>(
          find.descendant(of: infoFinder, matching: find.byType(Container)),
        )
        .firstWhere((container) {
          final decoration = container.decoration as BoxDecoration?;
          return decoration?.color != null &&
              decoration?.borderRadius == BorderRadius.circular(18);
        });
    final infoDecoration = infoCard.decoration! as BoxDecoration;
    expect(infoDecoration.borderRadius, BorderRadius.circular(18));
    expect(infoDecoration.border, isNull);
    expect(infoDecoration.gradient, isNull);
    expect(infoDecoration.color, Colors.white);
    expect(infoDecoration.boxShadow, hasLength(1));
    expect(infoDecoration.boxShadow!.single.blurRadius, 12);
    expect(infoDecoration.boxShadow!.single.color.a, closeTo(0.06, 0.001));
    expect(
      find.descendant(of: infoFinder, matching: find.text('Qabul tartibi')),
      findsOneWidget,
    );

    await tester.drag(
      find.byKey(const ValueKey('dashboard-scroll')),
      const Offset(0, -1000),
    );
    await tester.pump(const Duration(milliseconds: 900));
    final lastCard = tester.getRect(
      find.byKey(const ValueKey('dashboard-info-contact')),
    );
    final bottomBar = tester.getRect(
      find.byKey(const ValueKey('test-bottom-bar')),
    );
    expect(lastCard.bottom, lessThanOrEqualTo(bottomBar.top - 8));
  });
}
