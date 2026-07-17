import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../data/app_data.dart';
import '../../widgets/common.dart';
import '../../widgets/status_meta.dart';
import '../ariza/ariza_screen.dart';
import '../info/info_pages.dart';

/// Asosiy (dashboard) — salom + faol talon + tezkor amallar + info yorliqlari.
class DashboardScreen extends StatelessWidget {
  final void Function(int tab) onGoToTab;
  const DashboardScreen({super.key, required this.onGoToTab});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;
    final ticket = app.myTicket;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        // ── Salom banneri ──
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [scheme.primary, scheme.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${t.hello},',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14)),
                    const SizedBox(height: 3),
                    Text(
                      app.userName ?? (app.pinfl != null ? 'PINFL ${app.pinfl}' : t.citizen),
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(AppConfig.orgShort,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5)),
                  ],
                ),
              ),
              CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                child: const Icon(Icons.person, color: Colors.white, size: 30),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── Faol talon mini-kartasi ──
        if (ticket != null) ...[
          _ActiveTicketCard(onTap: () => onGoToTab(2)),
          const SizedBox(height: 20),
        ],

        // ── Tezkor amallar ──
        SectionLabel(t.quickActions, icon: Icons.bolt),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            _ActionTile(icon: Icons.confirmation_number, label: t.navGetQueue, onTap: () => onGoToTab(1)),
            _ActionTile(icon: Icons.monitor_heart, label: t.navQueueStatus, onTap: () => onGoToTab(2)),
            _ActionTile(icon: Icons.description_outlined, label: t.navMurojaat, onTap: () => onGoToTab(3)),
            _ActionTile(icon: Icons.smart_toy, label: t.navAi, onTap: () => onGoToTab(4)),
            _ActionTile(
              icon: Icons.edit_note,
              label: t.arizaTitle,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ArizaScreen())),
            ),
            _ActionTile(
              icon: Icons.help_outline,
              label: t.drawerFaq,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InfoPageScreen(page: InfoPage.faq))),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── Ma'lumot yorliqlari ──
        SectionLabel(t.navInfo, icon: Icons.info_outline),
        ...AppData.cards.map((c) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(c.icon, color: scheme.primary, size: 22),
                ),
                title: Text(c.title[lang]!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: Text(c.desc[lang]!, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  final page = InfoPage.values.firstWhere((p) => p.name == c.route, orElse: () => InfoPage.qabul);
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => InfoPageScreen(page: page)));
                },
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ActiveTicketCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ActiveTicketCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final ticket = app.myTicket!;
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.ticket(ticket.status, t);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: meta.color.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(meta.icon, color: meta.color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.activeTicketTitle,
                        style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6))),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(ticket.number, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        const SizedBox(width: 10),
                        Flexible(child: Text(meta.label, style: TextStyle(fontSize: 12.5, color: meta.color, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurface.withValues(alpha: 0.4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: scheme.primary, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
