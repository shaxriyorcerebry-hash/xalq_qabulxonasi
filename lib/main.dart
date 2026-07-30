import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'core/content_store.dart';
import 'core/directory_store.dart';
import 'core/session_store.dart';
import 'core/submission_store.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
