import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/status_meta.dart';

class MurojaatDetailScreen extends StatefulWidget {
  final Murojaat murojaat;
  final ValueChanged<MurojaatStatus> onStatusChanged;
  const MurojaatDetailScreen({super.key, required this.murojaat, required this.onStatusChanged});

  @override
  State<MurojaatDetailScreen> createState() => _MurojaatDetailScreenState();
}

class _MurojaatDetailScreenState extends State<MurojaatDetailScreen> {
  late Murojaat _m = widget.murojaat;
  String? _flash;

  void _confirm(bool done, AppState app) {
    // BACKEND: fuqaro tasdig'i (ADR-011) — "Qilindi"/"Qilinmadi" backendga yuboriladi.
    final newStatus = done ? MurojaatStatus.bajarildi : MurojaatStatus.bajarilmadi;
    setState(() {
      _m = _m.copyWith(status: newStatus);
      _flash = done ? app.t.doneThanks : app.t.notDoneSent;
    });
    widget.onStatusChanged(newStatus);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.murojaat(_m.status, t);
    final awaiting = _m.status == MurojaatStatus.bajarildiKutilmoqda;

    return Scaffold(
      appBar: AppBar(title: Text(_m.id)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // Status banner — status o'zgarganda fade + pastdan siljish bilan almashadi.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: Container(
                key: ValueKey(_m.status),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: meta.color.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(meta.icon, color: meta.color),
                    const SizedBox(width: 12),
                    Expanded(child: Text(meta.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: meta.color))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(_m.title[lang]!, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.2)),
            const SizedBox(height: 12),
            _meta(context, Icons.apartment_outlined, _m.directionName),
            const SizedBox(height: 6),
            _meta(context, Icons.event, '${t.submittedLabel}: ${_fmt(_m.createdAt)}'),
            if (_m.deadline != null) ...[
              const SizedBox(height: 6),
              _meta(context, Icons.timer_outlined, '${t.deadlineLabel}: ${_fmt(_m.deadline!)}'),
            ],
            const SizedBox(height: 18),
            Text(_m.body[lang]!, style: TextStyle(fontSize: 14.5, height: 1.45, color: scheme.onSurface.withValues(alpha: 0.85))),

            // Isbot + tasdiq (bajarildi_kutilmoqda)
            if (_m.isbot != null) ...[
              const SizedBox(height: 22),
              // Isbot paneli — yumshoq kirish animatsiyasi bilan.
              FadeSlideIn(
                begin: const Offset(0, 18),
                duration: const Duration(milliseconds: 400),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.assignment_turned_in_outlined, size: 18, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(t.isbotLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(_m.isbot![lang]!, style: TextStyle(fontSize: 14, height: 1.45, color: scheme.onSurface.withValues(alpha: 0.85))),
                    ],
                  ),
                ),
              ),
            ],

            if (awaiting) ...[
              const SizedBox(height: 22),
              Text(t.confirmQuestion, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              // Tasdiq tugmalari — isbot panelidan keyin yumshoq kiradi.
              FadeSlideIn(
                key: const ValueKey('confirm_row'),
                delay: const Duration(milliseconds: 90),
                begin: const Offset(0, 18),
                duration: const Duration(milliseconds: 400),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _confirm(false, app),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.error,
                          side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                        ),
                        icon: const Icon(Icons.close, size: 20),
                        label: Text(t.confirmNotDone),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _confirm(true, app),
                        icon: const Icon(Icons.check, size: 20),
                        label: Text(t.confirmDone),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_flash != null) ...[
              const SizedBox(height: 18),
              // Flash xabari paydo bo'lganda yumshoq kirish animatsiyasi.
              FadeSlideIn(
                key: const ValueKey('flash'),
                begin: const Offset(0, 14),
                duration: const Duration(milliseconds: 350),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: meta.color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: meta.color),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_flash!, style: TextStyle(fontSize: 13, color: meta.color, fontWeight: FontWeight.w600, height: 1.35))),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _meta(BuildContext context, IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.onSurface.withValues(alpha: 0.5)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.7)))),
      ],
    );
  }

  String _fmt(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}
