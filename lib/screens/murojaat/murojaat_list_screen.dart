import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/applications_api.dart';
import '../../core/app_state.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/deadline_countdown.dart';
import '../../widgets/fx.dart';
import '../../widgets/status_meta.dart';
import 'murojaat_detail_screen.dart';

/// Ro'yxat filtri (TZ §5 — holat bo'yicha).
enum _Filter { all, active, closed }

/// Kirish animatsiyasi qo'llaniladigan elementlar soni — taxminan bitta
/// ekranga sig'adigani. Qolganlari animatsiyasiz chiziladi.
const int _animatedCount = 6;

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
        _MurojaatHeader(t: t),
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
          // Kirish animatsiyasi faqat birinchi ekranga sig'adigan kartalarda:
          // uzun ro'yxatda har element uchun alohida kontroller ochish
          // sekin qurilmalarda sezilarli yuk berardi.
          ...List.generate(visible.length, (i) {
            final m = visible[i];
            final card = Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _MurojaatCard(
                m: m,
                lang: lang,
                t: t,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => MurojaatDetailScreen(
                    murojaat: m,
                    onChanged: (updated) => _replace(m.id, updated),
                  ),
                )),
              ),
            );
            if (i >= _animatedCount) return card;
            return Enter3D(
              delay: Duration(milliseconds: i * 55),
              duration: const Duration(milliseconds: 380),
              angle: 0.10,
              dy: 20,
              child: card,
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

/// Murojaat kartasi — chap tomonda status rangidagi 3D ikonka, o'ngда
/// sarlavha, raqam/sana va status chipi. Status rangi kartaning soyasida
/// ham yumshoq aks etadi.
class _MurojaatCard extends StatelessWidget {
  final Murojaat m;
  final Lang lang;
  final Tr t;
  final VoidCallback onTap;
  const _MurojaatCard({required this.m, required this.lang, required this.t, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ps = PathStatus.of(m.status, t); // soddalashtirilgan 3-holat
    final sub = scheme.onSurface.withValues(alpha: 0.6);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: ps.color.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ps.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(ps.icon, color: ps.color, size: 23),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // O'ngdagi status tab uchun joy qoldiriladi (right).
                            Padding(
                              padding: const EdgeInsets.only(right: 80),
                              child: Text(
                                m.title[lang]!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.25),
                              ),
                            ),
                            const SizedBox(height: 6),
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
                            // Qo'shimcha belgilar (chek/tasdiq/muddat) — bo'lsa.
                            if (m.queueTicket != null || m.confirmations > 0 || (m.deadline != null && m.isOpen)) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  // Kioskda olingan navbat taloni (bo'lsa) — «H-004».
                                  if (m.queueTicket != null)
                                    _Chip(
                                      color: StatusMeta.ticket(m.queueTicket!.status, t).color,
                                      icon: Icons.confirmation_number_outlined,
                                      label: m.queueTicket!.number,
                                    ),
                                  if (m.confirmations > 0)
                                    _miniBadge(StatusMeta(AppColors.blue, '+${m.confirmations}', Icons.how_to_reg)),
                                  // ADR-018 — jonli sanoq; muddat o'tsa o'zi qizil.
                                  if (m.deadline != null && m.isOpen) DeadlineCountdown(murojaat: m, compact: true),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Status — kartaning tepasiga yopishgan tab («Jonli» kabi).
            Positioned(top: 0, right: 16, child: IgnorePointer(child: StatusTab(ps))),
          ],
        ),
      ),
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
                  // Gradient/soya doim beriladi (faqat shaffofga o'tadi) —
                  // `null` ga o'tkazilsa almashganda xira dog' qolib ketadi.
                  gradient: LinearGradient(
                    colors: selected
                        ? AppGradients.brand
                        : const [Colors.transparent, Colors.transparent],
                  ),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: selected ? 0.26 : 0),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : scheme.onSurface.withValues(alpha: 0.6),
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

/// «Murojaatlarim» kreativ hero-header — brend gradient, shisha doiralar,
/// oq shisha ikonka (Navbat holati header'i uslubida).
class _MurojaatHeader extends StatelessWidget {
  final Tr t;
  const _MurojaatHeader({required this.t});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppGradients.brand,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: AppColors.navy.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            const Positioned(top: -28, right: -22, child: GlassCircle(size: 118)),
            const Positioned(bottom: -36, left: -26, child: GlassCircle(size: 98, opacity: 0.06)),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.folder_copy_rounded, color: Colors.white, size: 25),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(t.murojaatTitle,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1, letterSpacing: 0.1)),
                        const SizedBox(height: 4),
                        Text(t.murojaatSubtitle,
                            style: TextStyle(fontSize: 12.5, height: 1.3, color: Colors.white.withValues(alpha: 0.85))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String fmtDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
