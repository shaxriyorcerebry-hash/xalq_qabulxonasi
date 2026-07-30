import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/applications_api.dart';
import '../../core/app_state.dart';
import '../../core/directory_store.dart';
import '../../core/l10n.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
import '../../widgets/status_meta.dart';
import '../murojaat/murojaat_list_screen.dart' show fmtDate;

/// TZ §10 — murojaat raqami orqali holat tekshirish (ro'yxatdan o'tmasdan).
///
/// Jonli: `GET /applications/track/{number}` — token talab qilinmaydi,
/// javobda shaxsiy ma'lumot yo'q (raqam, holat, sarlavha, sanalar).
class StatusCheckScreen extends StatefulWidget {
  const StatusCheckScreen({super.key});

  @override
  State<StatusCheckScreen> createState() => _StatusCheckScreenState();
}

class _StatusCheckScreenState extends State<StatusCheckScreen> {
  final _api = ApplicationsApi();
  final _ctrl = TextEditingController();

  TrackResult? _result;

  /// Kiritishga oid xato — maydon ostida ko'rsatiladi.
  String? _error;

  /// Tarmoq/server xatosi — alohida blok (qayta urinish tugmasi bilan).
  String? _loadError;

  bool _loading = false;
  bool _searched = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _check(AppState app) async {
    FocusScope.of(context).unfocus();
    final t = app.t;
    final q = _ctrl.text.trim().toUpperCase();
    if (!q.startsWith('XQ-') || q.length < 8) {
      setState(() {
        _error = t.statusCheckInvalid;
        _result = null;
        _searched = false;
        _loadError = null;
      });
      return;
    }
    setState(() {
      _error = null;
      _loadError = null;
      _loading = true;
    });
    try {
      final found = await _api.track(q);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _searched = true;
        _result = found; // `null` → topilmadi
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _searched = false;
        _result = null;
        _loadError = switch (e) {
          ApiException(isRateLimited: true) => t.rateLimited,
          ApiException(statusCode: final c) when c != null && c >= 500 => t.serverError,
          _ => t.networkError,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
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
              onPressed: _loading ? null : () => _check(app),
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : const Icon(Icons.search, size: 20),
              label: Text(t.statusCheckBtn),
            ),
            const SizedBox(height: 20),
            if (_loadError != null) _errorBlock(scheme, t, () => _check(app)),
            if (_searched && _result == null && _loadError == null)
              _notFound(scheme, t.statusCheckNotFound),
            if (_result != null) _resultCard(context, _result!, t, app.lang),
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
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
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

  /// Tarmoq/server xatosi — qayta urinish tugmasi bilan.
  Widget _errorBlock(ColorScheme scheme, Tr t, VoidCallback onRetry) => FadeSlideIn(
        begin: const Offset(0, 14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(Icons.cloud_off_outlined, size: 44, color: scheme.error.withValues(alpha: 0.7)),
              const SizedBox(height: 12),
              Text(_loadError ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.4)),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(t.retry),
              ),
            ],
          ),
        ),
      );

  Widget _resultCard(BuildContext context, TrackResult r, Tr t, Lang lang) {
    final scheme = Theme.of(context).colorScheme;
    final meta = StatusMeta.murojaat(r.status, t);
    final directionName = DirectoryStore.instance.directionName(r.directionId, lang);
    return FadeSlideIn(
      begin: const Offset(0, 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: meta.color.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: meta.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(meta.icon, color: meta.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(meta.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: meta.color))),
              ],
            ),
            const Divider(height: 24),
            if (r.title.isNotEmpty) ...[
              Text(r.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.25)),
              const SizedBox(height: 10),
            ],
            _row(scheme, Icons.tag, r.number),
            const SizedBox(height: 6),
            // Kimga va qaysi yo'nalish — server id beradi, nom ma'lumotnomadan.
            if (t.receptionTargetName(r.receptionTarget).isNotEmpty) ...[
              _row(scheme, Icons.account_balance_outlined, t.receptionTargetName(r.receptionTarget)),
              const SizedBox(height: 6),
            ],
            if (directionName.isNotEmpty) ...[
              _row(scheme, Icons.list_alt_outlined, directionName),
              const SizedBox(height: 6),
            ],
            _row(scheme, Icons.event, '${t.submittedLabel}: ${fmtDate(r.createdAt)}'),
            if (r.completedAt != null) ...[
              const SizedBox(height: 6),
              _row(scheme, Icons.task_alt, '${t.mStCompleted}: ${fmtDate(r.completedAt!)}'),
            ],
            if (r.closedAt != null) ...[
              const SizedBox(height: 6),
              _row(scheme, Icons.check_circle_outline, '${t.mStClosed}: ${fmtDate(r.closedAt!)}'),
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
