import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../data/app_data.dart';
import '../widgets/common.dart';
import 'ai_chat_screen.dart';
import 'info/info_home_screen.dart';
import 'info/info_pages.dart';
import 'queue/queue_get_screen.dart';
import 'queue/queue_status_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final _tabs = const [
    InfoHomeScreen(),
    QueueGetScreen(),
    QueueStatusScreen(),
    AiChatScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    final titles = [t.navInfo, t.navGetQueue, t.navQueueStatus, t.navAi];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const BrandLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(titles[_index], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.1)),
                  Text(
                    AppConfig.orgShort,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: scheme.onSurface.withValues(alpha: 0.5)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: app.isDark ? t.lightMode : t.darkMode,
            icon: Icon(app.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: app.toggleTheme,
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: const _AppDrawer(),
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: t.navInfo,
          ),
          NavigationDestination(
            icon: const Icon(Icons.confirmation_number_outlined),
            selectedIcon: const Icon(Icons.confirmation_number),
            label: t.navGetQueue,
          ),
          NavigationDestination(
            icon: const Icon(Icons.monitor_heart_outlined),
            selectedIcon: const Icon(Icons.monitor_heart),
            label: t.navQueueStatus,
          ),
          NavigationDestination(
            icon: const Icon(Icons.smart_toy_outlined),
            selectedIcon: const Icon(Icons.smart_toy),
            label: t.navAi,
          ),
        ],
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;

    void openPage(InfoPage page) {
      Navigator.pop(context);
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => InfoPageScreen(page: page)));
    }

    return Drawer(
      backgroundColor: scheme.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [scheme.primary, scheme.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandLogo(size: 54),
                  const SizedBox(height: 14),
                  Text(
                    app.userName ?? t.guestBtn,
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppConfig.orgShort,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _tile(context, Icons.assignment_turned_in_outlined, t.drawerQabul, () => openPage(InfoPage.qabul)),
                  _tile(context, Icons.schedule_outlined, t.drawerJadval, () => openPage(InfoPage.jadval)),
                  _tile(context, Icons.apartment_outlined, t.drawerBolimlar, () => openPage(InfoPage.bolimlar)),
                  _tile(context, Icons.workspaces_outline, t.drawerXizmatlar, () => openPage(InfoPage.xizmatlar)),
                  _tile(context, Icons.help_outline, t.drawerFaq, () => openPage(InfoPage.faq)),
                  _tile(context, Icons.place_outlined, t.drawerContact, () => openPage(InfoPage.contact)),
                  const Divider(indent: 20, endIndent: 20, height: 24),
                  // Til
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Row(
                      children: [
                        Icon(Icons.language, size: 20, color: scheme.primary),
                        const SizedBox(width: 14),
                        Text(t.language, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                        const Spacer(),
                        const LanguageSwitch(compact: true),
                      ],
                    ),
                  ),
                  // Tema
                  SwitchListTile(
                    value: app.isDark,
                    onChanged: app.setDark,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    secondary: Icon(app.isDark ? Icons.dark_mode : Icons.light_mode_outlined, color: scheme.primary),
                    title: Text(t.darkMode, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            _tile(
              context,
              Icons.logout,
              t.logout,
              () => _confirmLogout(context),
              danger: true,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, VoidCallback onTap, {bool danger = false}) {
    final color = danger ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: color)),
      onTap: onTap,
      dense: true,
    );
  }

  void _confirmLogout(BuildContext context) {
    final app = context.read<AppState>();
    final t = app.t;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.logout),
        content: Text(t.logoutConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              Navigator.pop(ctx);
              app.logout();
            },
            child: Text(t.logout),
          ),
        ],
      ),
    );
  }
}
