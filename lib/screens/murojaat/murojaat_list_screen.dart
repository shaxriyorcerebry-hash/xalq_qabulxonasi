import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/l10n.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
import '../../widgets/deadline_countdown.dart';
import '../../widgets/fx.dart';
import '../../widgets/status_meta.dart';
import 'murojaat_detail_screen.dart';

/// Ro'yxat filtri (TZ §5 — holat bo'yicha).
enum _Filter { all, active, closed }

const _closedStatuses = {
  MurojaatStatus.yopildi,
  MurojaatStatus.radEtildi,
  MurojaatStatus.bekorQilindi,
};

class MurojaatListScreen extends StatefulWidget {
  /// `true` bo'lsa alohida sahifa (drawer'dan push) — o'z AppBar'i bilan.
  final bool asPage;
  const MurojaatListScreen({super.key, this.asPage = false});

  @override
  State<MurojaatListScreen> createState() => _MurojaatListScreenState();
}

class _MurojaatListScreenState extends State<MurojaatListScreen> {
  // BACKEND: GET /applications (fuqaro murojaatlari) tayyor bo'lganda API'dan olinadi (ADR-011 / TZ §10).
  final List<Murojaat> _items = AppData.demoMurojaatlar();
  _Filter _filter = _Filter.all;

  void _replace(String id, Murojaat updated) {
    final i = _items.indexWhere((m) => m.id == id);
    if (i >= 0) setState(() => _items[i] = updated);
  }

  List<Murojaat> get _visible {
    switch (_filter) {
      case _Filter.all:
        return _items;
      case _Filter.active:
        return _items.where((m) => !_closedStatuses.contains(m.status)).toList();
      case _Filter.closed:
        return _items.where((m) => _closedStatuses.contains(m.status)).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final visible = _visible;

    final list = ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        ScreenHeader(title: t.murojaatTitle, subtitle: t.murojaatSubtitle, icon: Icons.description_outlined),
        const SizedBox(height: 16),
        _FilterBar(
          filter: _filter,
          t: t,
          onChanged: (f) => setState(() => _filter = f),
        ),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          _empty(context, t.noMurojaat)
        else
          ...List.generate(visible.length, (i) {
            final m = visible[i];
            return FadeSlideIn(
              delay: Duration(milliseconds: i * 65),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Tilt3D(
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => MurojaatDetailScreen(
                          murojaat: m,
                          onChanged: (updated) => _replace(m.id, updated),
                        ),
                      )),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _CardBody(m: m, lang: lang, t: t),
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

class _CardBody extends StatelessWidget {
  final Murojaat m;
  final Lang lang;
  final Tr t;
  const _CardBody({required this.m, required this.lang, required this.t});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.murojaat(m.status, t);
    final sub = scheme.onSurface.withValues(alpha: 0.6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(m.title[lang]!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
            const SizedBox(width: 8),
            _Chip(color: meta.color, icon: meta.icon, label: meta.label),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.tag, size: 14, color: sub),
            const SizedBox(width: 4),
            Text(m.number, style: TextStyle(fontSize: 12.5, color: sub, fontWeight: FontWeight.w600)),
            const SizedBox(width: 14),
            Icon(Icons.event, size: 14, color: sub),
            const SizedBox(width: 4),
            Text(fmtDate(m.createdAt), style: TextStyle(fontSize: 12.5, color: sub)),
          ],
        ),
        if (m.priority != MurojaatPriority.normal || (m.deadline != null && m.isOpen) || m.confirmations > 0) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (m.priority != MurojaatPriority.normal)
                _miniBadge(StatusMeta.priority(m.priority, t)),
              if (m.confirmations > 0)
                _miniBadge(StatusMeta(const Color(0xFF1E5FBF), '+${m.confirmations}', Icons.how_to_reg)),
              // ADR-018 — jonli sanoq; muddat o'tgan bo'lsa o'zi qizil ko'rsatadi.
              if (m.deadline != null && m.isOpen) DeadlineCountdown(murojaat: m, compact: true),
            ],
          ),
        ],
      ],
    );
  }

  Widget _miniBadge(StatusMeta meta) => _Chip(color: meta.color, icon: meta.icon, label: meta.label);
}

class _FilterBar extends StatelessWidget {
  final _Filter filter;
  final Tr t;
  final ValueChanged<_Filter> onChanged;
  const _FilterBar({required this.filter, required this.t, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final items = [
      (_Filter.all, t.filterAll),
      (_Filter.active, t.filterActive),
      (_Filter.closed, t.filterClosed),
    ];
    return Row(
      children: items.map((e) {
        final selected = e.$1 == filter;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(e.$2),
            selected: selected,
            onSelected: (_) => onChanged(e.$1),
          ),
        );
      }).toList(),
    );
  }
}

class _Chip extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  const _Chip({required this.color, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

String fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
