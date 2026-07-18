import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import 'ai_chat_screen.dart';
import 'ariza/ariza_screen.dart';
import 'home/dashboard_screen.dart';
import 'info/info_pages.dart';
import 'murojaat/murojaat_list_screen.dart';
import 'queue/queue_get_screen.dart';
import 'queue/queue_status_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _goToTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;

    final tabs = [
      DashboardScreen(onGoToTab: _goToTab),
      const QueueGetScreen(),
      const QueueStatusScreen(),
      const AiChatScreen(),
    ];

    return Scaffold(
      extendBody: true, // suzuvchi bottom bar orqasidan kontent ko'rinsin
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: const Align(
          alignment: Alignment.centerLeft,
          child: LanguageSwitch(compact: true),
        ),
        actions: [
          IconButton(
            tooltip: app.isDark ? t.lightMode : t.darkMode,
            icon: Icon(app.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: app.toggleTheme,
          ),
          Builder(
            builder: (ctx) => IconButton(
              tooltip: t.menu,
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(ctx).openEndDrawer(),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      endDrawer: const _AppDrawer(),
      // Tab almashganda yumshoq fade (holat saqlanadi)
      body: FadeIndexedStack(index: _index, children: tabs),
      bottomNavigationBar: _CreativeBottomBar(
        index: _index,
        onSelect: _goToTab,
        items: [
          _NavItem(Icons.home_outlined, Icons.home_rounded, t.navHome),
          _NavItem(Icons.confirmation_number_outlined, Icons.confirmation_number, t.navGetQueue),
          _NavItem(Icons.monitor_heart_outlined, Icons.monitor_heart, t.navQueueStatus),
          _NavItem(Icons.smart_toy_outlined, Icons.smart_toy, t.navAi),
        ],
      ),
    );
  }
}

// ── Kreativ suzuvchi bottom bar (tanlangan element — to'ldirilgan pill) ──
class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}

class _CreativeBottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<_NavItem> items;
  const _CreativeBottomBar({required this.index, required this.onSelect, required this.items});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      // Bar animatsiyalari atrofdagi UI'ni qayta chizdirmasligi uchun alohida layer
      child: RepaintBoundary(
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, 6)),
            ],
          ),
          child: Row(
            children: List.generate(items.length, (i) {
              final it = items[i];
              final selected = index == i;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: selected ? scheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Tanlangan ikonka yumshoq kattalashadi
                        AnimatedScale(
                          scale: selected ? 1.0 : 0.9,
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          child: Icon(selected ? it.activeIcon : it.icon, size: 22, color: selected ? Colors.white : scheme.onSurface.withValues(alpha: 0.5)),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          it.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : scheme.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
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

    void push(Widget screen) {
      Navigator.pop(context);
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    }

    return Drawer(
      backgroundColor: scheme.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [scheme.primary, scheme.secondary], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandLogo(size: 66),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Xalq qabulxonasi',
                          style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1.15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    app.userName ?? (app.pinfl != null ? 'PINFL ${app.pinfl}' : t.guestBtn),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  // Punktlar o'ngdan ketma-ket (stagger) kirib keladi —
                  // drawer o'ngdan ochilgani uchun siljish ham o'ngdan
                  FadeSlideIn(
                    begin: const Offset(18, 0),
                    child: _tile(context, Icons.description_outlined, t.navMurojaat, () => push(const MurojaatListScreen(asPage: true)), highlight: true),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 40),
                    begin: const Offset(18, 0),
                    child: _tile(context, Icons.edit_note, t.drawerAriza, () => push(const ArizaScreen())),
                  ),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 80),
                    begin: Offset(18, 0),
                    child: Divider(indent: 20, endIndent: 20, height: 16),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    begin: const Offset(18, 0),
                    child: _tile(context, Icons.schedule_outlined, t.drawerJadval, () => push(const InfoPageScreen(page: InfoPage.jadval))),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 160),
                    begin: const Offset(18, 0),
                    child: _tile(context, Icons.help_outline, t.drawerFaq, () => push(const InfoPageScreen(page: InfoPage.faq))),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 200),
                    begin: const Offset(18, 0),
                    child: _tile(context, Icons.place_outlined, t.drawerContact, () => push(const InfoPageScreen(page: InfoPage.contact))),
                  ),
                  const FadeSlideIn(
                    delay: Duration(milliseconds: 240),
                    begin: Offset(18, 0),
                    child: Divider(indent: 20, endIndent: 20, height: 24),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 280),
                    begin: const Offset(18, 0),
                    child: SwitchListTile(
                      value: app.isDark,
                      onChanged: app.setDark,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                      secondary: Icon(app.isDark ? Icons.dark_mode : Icons.light_mode_outlined, color: scheme.primary),
                      title: Text(t.darkMode, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            _tile(context, Icons.logout, t.logout, () => _confirmLogout(context), danger: true),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, VoidCallback onTap, {bool danger = false, bool highlight = false}) {
    final scheme = Theme.of(context).colorScheme;
    final color = danger ? scheme.error : (highlight ? scheme.primary : null);
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(fontSize: 14.5, fontWeight: highlight ? FontWeight.w700 : FontWeight.w500, color: color)),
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
