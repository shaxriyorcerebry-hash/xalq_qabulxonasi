import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:xalq_qabulxonasi/api/api_client.dart';
import 'package:xalq_qabulxonasi/api/queue_api.dart';
import 'package:xalq_qabulxonasi/core/app_state.dart';
import 'package:xalq_qabulxonasi/core/content_store.dart';
import 'package:xalq_qabulxonasi/models/models.dart';
import 'package:xalq_qabulxonasi/screens/queue/queue_get_screen.dart';
import 'package:xalq_qabulxonasi/widgets/picker_sheet.dart';

void main() {
  testWidgets('navbat ekrani sessiyadagi passport va ismni APIga uzatadi', (
    tester,
  ) async {
    final api = _FakeQueueApi();
    final app = AppState()
      ..login(
        passport: 'AA1234567',
        name: 'Karimov Jamshid',
        token: 'test-token',
      );

    await _pumpQueueScreen(tester, app: app, api: api);
    await _selectDirectionAndSubmit(tester);

    expect(api.passportSeries, 'AA1234567');
    expect(api.citizenName, 'Karimov Jamshid');
    expect(app.myTicket?.number, 'H-001');
  });

  testWidgets('API xatosida soxta talon yaratilmaydi', (tester) async {
    final api = _FakeQueueApi(
      error: const ApiException('server_validation', statusCode: 422),
    );
    final app = AppState()
      ..login(
        passport: 'AA1234567',
        name: 'Karimov Jamshid',
        token: 'test-token',
      );

    await _pumpQueueScreen(tester, app: app, api: api);
    await _selectDirectionAndSubmit(tester);

    expect(app.myTicket, isNull);
    expect(find.text('server_validation'), findsOneWidget);
  });

  testWidgets('navbat bosqichlari naqsh ustida xiralashmaydi', (tester) async {
    final api = _FakeQueueApi();
    final app = AppState()
      ..login(
        passport: 'AA1234567',
        name: 'Karimov Jamshid',
        token: 'test-token',
      );

    await _pumpQueueScreen(tester, app: app, api: api);

    final directionStep = find.ancestor(
      of: find.text("Yo'nalish"),
      matching: find.byType(StepCard),
    );
    expect(directionStep, findsOneWidget);
    expect(
      find.descendant(of: directionStep, matching: find.byType(Opacity)),
      findsNothing,
    );

    // Karta yuzasi **to'liq shaffofsiz** — orqadagi naqsh undan o'tib
    // ko'rinmasligi kerak.
    final surface = tester.widget<Material>(
      find.descendant(of: directionStep, matching: find.byType(Material)).first,
    );
    expect(surface.color!.a, 1);

    // Soya bitta va `Material`dan **tashqarida** — ichkarida berilsa
    // `clipBehavior` uni karta ichiga qirqib, oq fonni kulrang qilardi.
    final shadowLayer = tester.widget<DecoratedBox>(
      find.descendant(of: directionStep, matching: find.byType(DecoratedBox)).first,
    );
    expect((shadowLayer.decoration as BoxDecoration).boxShadow, hasLength(1));
  });
}

Future<void> _pumpQueueScreen(
  WidgetTester tester, {
  required AppState app,
  required QueueApi api,
}) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: app),
        ChangeNotifierProvider.value(value: ContentStore.instance),
      ],
      child: MaterialApp(
        home: Scaffold(body: QueueGetScreen(api: api)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _selectDirectionAndSubmit(WidgetTester tester) async {
  await tester.tap(find.text("Yo'nalish"));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Huquqiy maslahat').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Navbat olish'));
  await tester.pumpAndSettle();
}

class _FakeQueueApi extends QueueApi {
  _FakeQueueApi({this.error});

  final ApiException? error;
  String? passportSeries;
  String? citizenName;

  @override
  Future<List<ReceptionPoint>> getReceptionPoints() async => const [
    ReceptionPoint(
      id: 2,
      nameUz: 'Hokim qabuli',
      nameRu: 'Приём хокима',
      roomNumber: '102',
      ticketPrefix: 'H',
      receptionTarget: 'prezident',
    ),
  ];

  @override
  Future<List<Direction>> getDirections() async => const [
    Direction(
      id: 7,
      nameUz: 'Huquqiy maslahat',
      nameRu: 'Юридическая консультация',
      room: '102',
    ),
  ];

  @override
  Future<Ticket> createTicket({
    int? receptionPointId,
    required Direction direction,
    int? issueId,
    required String apiLang,
    required String directionName,
    String? passportSeries,
    String? citizenName,
  }) async {
    this.passportSeries = passportSeries;
    this.citizenName = citizenName;
    if (error != null) throw error!;
    return const Ticket(
      number: 'H-001',
      qrToken: 'ticket-token',
      directionName: 'Huquqiy maslahat',
      room: '102',
      position: 1,
    );
  }
}
