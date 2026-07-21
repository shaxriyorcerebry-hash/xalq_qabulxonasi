import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
import '../../widgets/status_meta.dart';
import '../murojaat/murojaat_list_screen.dart' show fmtDate;

/// TZ §10 — murojaat raqami orqali holat tekshirish (ro'yxatdan o'tmasdan).
class StatusCheckScreen extends StatefulWidget {
  const StatusCheckScreen({super.key});

  @override
  State<StatusCheckScreen> createState() => _StatusCheckScreenState();
}

class _StatusCheckScreenState extends State<StatusCheckScreen> {
  final _ctrl = TextEditingController();
  Murojaat? _result;
  String? _error;
  bool _searched = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _check(AppState app) {
    FocusScope.of(context).unfocus();
    final q = _ctrl.text.trim().toUpperCase();
    if (!q.startsWith('XQ-') || q.length < 8) {
      setState(() {
        _error = app.t.statusCheckInvalid;
        _result = null;
        _searched = false;
      });
      return;
    }
    // BACKEND: GET /applications/status?number=... (ro'yxatsiz) — hozir demo ro'yxatidan.
    final found = AppData.demoMurojaatlar().where((m) => m.number.toUpperCase() == q).toList();
    setState(() {
      _error = null;
      _searched = true;
      _result = found.isEmpty ? null : found.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(t.statusCheckTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            ScreenHeader(title: t.statusCheckTitle, subtitle: t.statusCheckSubtitle, icon: Icons.travel_explore_outlined),
            const SizedBox(height: 20),
            TextField(
              controller: _ctrl,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: t.statusCheckHint,
                prefixIcon: const Icon(Icons.tag),
                errorText: _error,
              ),
              onSubmitted: (_) => _check(app),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _check(app),
              icon: const Icon(Icons.search, size: 20),
              label: Text(t.statusCheckBtn),
            ),
            const SizedBox(height: 20),
            if (_searched && _result == null)
              _notFound(scheme, t.statusCheckNotFound),
            if (_result != null) _resultCard(context, _result!, lang, t),
          ],
        ),
      ),
    );
  }

  Widget _notFound(ColorScheme scheme, String text) => FadeSlideIn(
        begin: const Offset(0, 14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            children: [
              Icon(Icons.search_off, size: 48, color: scheme.onSurface.withValues(alpha: 0.25)),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  Widget _resultCard(BuildContext context, Murojaat m, lang, t) {
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.murojaat(m.status, t);
    return FadeSlideIn(
      begin: const Offset(0, 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: meta.color.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(meta.icon, color: meta.color),
                const SizedBox(width: 10),
                Expanded(child: Text(meta.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: meta.color))),
              ],
            ),
            const Divider(height: 24),
            Text(m.title[lang]!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            _row(scheme, Icons.tag, m.number),
            const SizedBox(height: 6),
            _row(scheme, Icons.category_outlined, m.category[lang]!),
            const SizedBox(height: 6),
            _row(scheme, Icons.event, '${t.submittedLabel}: ${fmtDate(m.createdAt)}'),
            if (m.deadline != null) ...[
              const SizedBox(height: 6),
              _row(scheme, Icons.timer_outlined, '${t.deadlineLabel}: ${fmtDate(m.deadline!)}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(ColorScheme scheme, IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 16, color: scheme.onSurface.withValues(alpha: 0.5)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.75)))),
        ],
      );
}
