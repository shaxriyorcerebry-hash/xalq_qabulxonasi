import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:xalq_qabulxonasi/core/app_state.dart';
import 'package:xalq_qabulxonasi/core/theme.dart';
import 'package:xalq_qabulxonasi/screens/drawer_menu.dart';

void main() {
  testWidgets('drawer zamonaviy guruhlangan kartalarda chiziladi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final app = AppState()
      ..login(
        passport: 'AA1234567',
        name: 'Karimov Jamshid',
        token: 'test-token',
      );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: app,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: DrawerMenu()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('drawer-profile-card')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('drawer-navigation-card')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('drawer-settings-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('drawer-logout')), findsOneWidget);
    // Ism doira yonida ustma-ust: familiya (tepada) + ism (pastda).
    expect(find.text('Karimov'), findsOneWidget);
    expect(find.text('Jamshid'), findsOneWidget);
    expect(find.text('Fuqaro'), findsOneWidget);

    final profileCard = tester.widget<Container>(
      find.byKey(const ValueKey('drawer-profile-card')),
    );
    final decoration = profileCard.decoration! as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(24));
    expect(decoration.gradient, isNotNull);
    expect(decoration.boxShadow, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
