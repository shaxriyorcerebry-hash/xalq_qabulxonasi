import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
import '../../widgets/status_meta.dart';
import 'murojaat_detail_screen.dart';

class MurojaatListScreen extends StatefulWidget {
  /// `true` bo'lsa alohida sahifa (drawer'dan push) — o'z AppBar'i bilan.
  final bool asPage;
  const MurojaatListScreen({super.key, this.asPage = false});

  @override
  State<MurojaatListScreen> createState() => _MurojaatListScreenState();
}

class _MurojaatListScreenState extends State<MurojaatListScreen> {
  // BACKEND: GET /panel/... (murojaat tarixi) tayyor bo'lganda shu ro'yxat API'dan olinadi (ADR-011).
  final List<Murojaat> _items = AppData.demoMurojaatlar();

  void _update(int i, MurojaatStatus status) {
    setState(() => _items[i] = _items[i].copyWith(status: status));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;

    final list = ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        ScreenHeader(title: t.murojaatTitle, subtitle: t.murojaatSubtitle, icon: Icons.description_outlined),
        const SizedBox(height: 20),
        if (_items.isEmpty)
          _empty(context, t.noMurojaat)
        else
          ...List.generate(_items.length, (i) {
            final m = _items[i];
            final meta = StatusMeta.murojaat(m.status, t);
            // Kartalar ketma-ket (stagger) kiradi, bosilganda yumshoq kichrayadi.
            return FadeSlideIn(
              delay: Duration(milliseconds: i * 65),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Pressable(
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => MurojaatDetailScreen(
                          murojaat: m,
                          onStatusChanged: (s) => _update(i, s),
                        ),
                      )),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(m.title[lang]!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
                                const SizedBox(width: 8),
                                _StatusChip(meta: meta),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.tag, size: 14, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                                const SizedBox(width: 4),
                                Text(m.id, style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                                const SizedBox(width: 14),
                                Icon(Icons.event, size: 14, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                                const SizedBox(width: 4),
                                Text(_fmtDate(m.createdAt), style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );

    if (!widget.asPage) return list;
    return Scaffold(
      appBar: AppBar(title: Text(t.murojaatTitle)),
      body: SafeArea(child: list),
    );
  }

  Widget _empty(BuildContext context, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 54, color: scheme.onSurface.withValues(alpha: 0.25)),
          const SizedBox(height: 14),
          Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

String _fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

class _StatusChip extends StatelessWidget {
  final StatusMeta meta;
  const _StatusChip({required this.meta});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: meta.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(meta.icon, size: 13, color: meta.color),
          const SizedBox(width: 5),
          Text(meta.label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: meta.color)),
        ],
      ),
    );
  }
}
