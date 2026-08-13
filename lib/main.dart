import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'core/content_store.dart';
import 'core/directory_store.dart';
import 'core/profile_store.dart';
import 'core/session_store.dart';
import 'core/submission_store.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Ekranni to'liq egallash (edge-to-edge) ──
  // Ayrim qurilmalarda tizimning o'z navigatsiya paneli (3 tugma yoki
  // "pill") ilova ostida qora tasma bo'lib turardi. `edgeToEdge` da u
  // **shaffof** bo'lib, ilova foni ostidan ko'rinadi — ekran to'liq
  // ishlatiladi va suzuvchi bottom bar tizim paneli bilan urishmaydi
  // (ekranlar `SafeArea` bilan himoyalangan).
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    // Android tizim panel ostiga o'zi "scrim" qo'shmasin.
    systemNavigationBarContrastEnforced: false,
  ));

  // Saqlangan sessiya/sozlamalarni splashdan oldin o'qiymiz — shunda ilova
  // to'g'ridan-to'g'ri kerakli ekrandan ochiladi (login "sakramaydi").
  await SessionStore.init();
  // Yuborilgan murojaatlarning tanlangan yo'li (yo'nalish/masala) —
  // server bu maydonlarni qaytarmaydi, shuning uchun qurilmada saqlanadi.
  await SubmissionStore.init();
  // Yo'nalish/masala ma'lumotnomasi — murojaat javobida faqat `direction_id`
  // kelsa, nom shu keshdan olinadi (`/kiosk/directions`, tokensiz).
  await DirectoryStore.instance.init();
  // Ma'lumot bo'limlari keshi — splash ko'rinib turganda diskdan o'qiladi va
  // fonda serverdan yangilanadi (tarmoq kutilmaydi).
  await ContentStore.instance.init();
  // Profil va hududlar keshi — profil ekrani har ochilganda emas, faqat
  // sovuq startda (yoki fuqaro pastga tortganda) serverdan yangilanadi.
  await ProfileStore.instance.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()..restore()),
        ChangeNotifierProvider.value(value: ContentStore.instance),
      ],
      child: const XalqQabulxonasiApp(),
    ),
  );
}

class XalqQabulxonasiApp extends StatelessWidget {
  const XalqQabulxonasiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return MaterialApp(
      title: 'Xalq qabulxonasi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: app.themeMode,
      // Tizim shrifti juda katta qilib qo'yilgan qurilmalarda kartalar
      // «to'lib ketmasin» — masshtab oqilona oraliqda ushlanadi.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.25),
          ),
          child: child!,
        );
      },
      home: const _Root(),
    );
  }
}

/// Splash → (login | home). Splash ilovaga kirishdan oldin bir marta ishlaydi.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return AnimatedSwitcher(
      // Qisqa o'tish — splash logotipni allaqachon login joyiga olib kelgan,
      // shuning uchun almashinuv sezilmasligi kerak.
      duration: const Duration(milliseconds: 220),
      child: !_splashDone
          ? SplashScreen(
              key: const ValueKey('splash'),
              onDone: () => setState(() => _splashDone = true),
            )
          : KeyedSubtree(
              key: ValueKey(app.isAuthed),
              child: app.isAuthed ? const HomeShell() : const LoginScreen(),
            ),
    );
  }
}
