import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'core/theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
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
      duration: const Duration(milliseconds: 450),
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
