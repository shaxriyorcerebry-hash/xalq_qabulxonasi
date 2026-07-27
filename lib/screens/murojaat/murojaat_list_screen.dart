import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/applications_api.dart';
import '../../core/app_state.dart';
import '../../core/l10n.dart';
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
  final _api = ApplicationsApi();

  // `GET /applications/mine` — jonli. `null` yuklanmoqda, `_error` — xato.
  List<Murojaat> _items = [];
  bool _loading = true;
  String? _error;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    // Mehmon — serverда murojaatlari yo'q (token yo'q) → bo'sh ro'yxat.
    if (app.token == null) {
      if (mounted) setState(() { _items = []; _loading = false; _error = null; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final items = await _api.fetchMine();
      if (!mounted) return;
      setState(() { _items = items; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      final t = context.read<AppState>().t;
      setState(() {
        _loading = false;
        // Fuqaroga xom DioException emas, tushunarli sabab ko'rsatiladi.
        _error = switch (e) {
          ApiException(isUnauthorized: true) => t.sessionExpired,
          ApiException(statusCode: final c) when c != null && c >= 500 => t.serverError,
          ApiException(:final message) => message,
          _ => t.networkError,
        };
      });
    }
  }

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
        if (_loading)
          const Padding(padding: EdgeInsets.symmetric(vertical: 60), child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          _errorView(context, t)
        else if (visible.isEmpty)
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

    // Pastga tortib yangilash (jonli ro'yxat).
    final refreshable = RefreshIndicator(onRefresh: _load, child: list);
    if (!widget.asPage) return refreshable;
    return Scaffold(
      appBar: AppBar(title: Text(t.murojaatTitle)),
      body: SafeArea(child: refreshable),
    );
  }

  Widget _errorView(BuildContext context, Tr t) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, size: 48, color: scheme.error.withValues(alpha: 0.7)),
          const SizedBox(height: 12),
          Text(t.loadError, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(_error ?? '', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.6))),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh, size: 18), label: Text(t.retry)),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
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
    final scheme = Theme.of(context).colorScheme;
    final items = [
      (_Filter.all, t.filterAll),
      (_Filter.active, t.filterActive),
      (_Filter.closed, t.filterClosed),
    ];

    // Segment panel: butun panel yumshoq fonda, tanlangan band ustiga
    // "suzib chiqadi". Chegara yo'q, belgi (✓) yo'q — sof minimalizm.
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: items.map((e) {
          final selected = e.$1 == filter;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(e.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected ? scheme.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.07),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                  child: Text(e.$2, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
          );
        }).toList(),
      ),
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
