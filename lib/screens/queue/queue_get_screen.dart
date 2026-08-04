import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/api_client.dart';
import '../../api/queue_api.dart';
import '../../core/app_state.dart';
import '../../core/content_store.dart';
import '../../core/qr_brightness.dart';
import '../../core/reception_window.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';
import '../../widgets/picker_sheet.dart';

/// Navbat olish — qadamli tanlov, har qadam **modal oynada**:
///  1. Qabul manzili (bir nechta bo'lsa) → talon prefiksi
///  2. Yo'nalish (mavzu)
///  3. Masala (yo'nalish ichidagi)
/// Hammasi to'lgach pastdagi «Navbat olish» tugmasi faollashadi.
///
/// ⏰ **Hokim qabuli** uchun navbat faqat **belgilangan kun va soatda**
/// beriladi — vaqt [ReceptionWindow] orqali **shaxsiy qabul jadvalidan**
/// (viloyat hokimi yozuvi) olinadi, alohida sozlama yo'q.
///
/// Ekranda uzun ro'yxatlar yoyilmaydi — faqat uchta ixcham tanlov kartasi,
/// shuning uchun dizayn siqilmaydi va istalgan qadamni qayta ochish oson.
class QueueGetScreen extends StatefulWidget {
  const QueueGetScreen({super.key, this.api});

  /// Testlarda request parametrlarini tekshirish uchun API almashtirilishi mumkin.
  final QueueApi? api;

  @override
  State<QueueGetScreen> createState() => _QueueGetScreenState();
}

class _QueueGetScreenState extends State<QueueGetScreen> {
  late final QueueApi _api;

  List<ReceptionPoint> _points = const [];
  List<Direction> _directions = const [];

  ReceptionPoint? _point;
  Direction? _direction;

  /// `null` — tanlanmagan · `-1` — «Boshqa masala» (`issue_id` yuborilmaydi).
  int? _issue;

  bool _loading = true;
  bool _offline = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? QueueApi();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _offline = false;
    });
    try {
      final points = await _api.getReceptionPoints();
      final dirs = await _api.getDirections();
      if (!mounted) return;
      setState(() {
        // Navbat olishda **barcha** manzillar ko'rinadi — Prezident Xalq
        // qabulxonasi ham (2026-07-30 qarori). Vaqt cheklovi manzilga qarab
        // qo'llanadi: jadvalda yozuvi bo'lgani oyna bo'yicha, qolgani doim ochiq.
        _points = points.isEmpty ? AppData.receptionPoints : points;
        _directions = dirs.isEmpty ? AppData.directions : dirs;
        _offline = points.isEmpty || dirs.isEmpty;
        _loading = false;
        // Bitta manzil bo'lsa — avtomatik tanlanadi.
        if (_points.length == 1) _point = _points.first;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _points = AppData.receptionPoints;
        _directions = AppData.directions;
        _offline = true;
        _loading = false;
        if (_points.length == 1) _point = _points.first;
      });
    }
  }

  bool get _ready =>
      _point != null && _direction != null && (_direction!.issues.isEmpty || _issue != null);

  /// Qabul manzili qadami — faqat **bir nechta** variant bo'lganda ko'rsatiladi.
  /// Prezident qabulxonasi olib tashlangach bitta manzil qoladi: u avtomatik
  /// tanlanadi va fuqaro bitta bandli ro'yxatni ochib o'tirmaydi.
  bool get _showPointStep => _points.length > 1;

  /// Ko'rinadigan qadam raqami: manzil qadami yashirilsa qolganlari 1 dan sanaladi.
  int _stepNo(int index) => _showPointStep ? index + 1 : index;

  /// Navbat oynasi tanlangan manzilga qo'llanadimi.
  ///
  /// `window == null` — bu manzil uchun shaxsiy qabul jadvalida yozuv yo'q
  /// (Prezident Xalq qabulxonasi hozir shunday) yoki jadval hali yuklanmagan.
  /// Ikkala holatda ham cheklov **qo'llanmaydi**: noma'lum jadval sababli
  /// talonni umuman bermaslik xatodan yomonroq.
  bool _blockedBy(ReceptionWindow? window, DateTime now) =>
      window != null && !window.isOpenAt(now);

  /// «chorshanba, 10:00» — keyingi qabul boshlanadigan payt.
  String _nextOpeningLabel(AppState app, ReceptionWindow window) {
    final next = window.nextOpening(DateTime.now());
    final hh = next.hour.toString().padLeft(2, '0');
    final mm = next.minute.toString().padLeft(2, '0');
    return '${app.t.weekdayName(next.weekday)}, $hh:$mm';
  }

  String? get _issueLabel {
    final dir = _direction;
    if (dir == null) return null;
    if (_issue == -1) return context.read<AppState>().t.otherIssue;
    if (_issue != null && _issue! >= 0) {
      return dir.issues[_issue!].name(context.read<AppState>().lang);
    }
    return null;
  }

  // ── Modal tanlovlar ───────────────────────────────────────────────

  Future<void> _pickPoint(AppState app) async {
    final res = await PickerSheet.show<int>(
      context,
      title: app.t.selectReceptionPoint,
      subtitle: app.t.selectReceptionHint,
      items: [
        for (var i = 0; i < _points.length; i++)
          PickerItem(
            value: i,
            label: _points[i].name(app.lang),
            trailing: _points[i].ticketPrefix == null ? null : '${_points[i].ticketPrefix}-001',
            subtitle: (_points[i].roomNumber ?? '').isEmpty
                ? null
                : '${app.t.room} ${_points[i].roomNumber}',
            icon: _points[i].ticketPrefix == 'H' ? Icons.gavel_outlined : Icons.account_balance_outlined,
            selected: _point == _points[i],
          ),
      ],
    );
    if (res == null || !mounted) return;
    setState(() {
      _point = _points[res];
      _direction = null; // manzil o'zgardi → keyingi qadamlar qayta tanlanadi
      _issue = null;
    });
  }

  Future<void> _pickDirection(AppState app) async {
    final res = await PickerSheet.show<int>(
      context,
      title: app.t.selectDirection,
      items: [
        for (var i = 0; i < _directions.length; i++)
          PickerItem(
            value: i,
            label: _directions[i].name(app.lang),
            subtitle: _directions[i].department,
            icon: AppData.directionIcon(i),
            selected: _direction == _directions[i],
          ),
      ],
    );
    if (res == null || !mounted) return;
    setState(() {
      _direction = _directions[res];
      _issue = null;
    });
    // Yo'nalishda masala bo'lsa — darhol keyingi modalni ochamiz (uzluksiz oqim).
    if (_direction!.issues.isNotEmpty && mounted) _pickIssue(app);
  }

  Future<void> _pickIssue(AppState app) async {
    final dir = _direction;
    if (dir == null || dir.issues.isEmpty) return;
    final res = await PickerSheet.show<int>(
      context,
      title: app.t.selectIssue,
      subtitle: dir.name(app.lang),
      items: [
        for (var i = 0; i < dir.issues.length; i++)
          PickerItem(
            value: i,
            label: dir.issues[i].name(app.lang),
            icon: Icons.help_outline,
            selected: _issue == i,
          ),
        PickerItem(
          value: -1,
          label: app.t.otherIssue,
          icon: Icons.add_circle_outline,
          selected: _issue == -1,
          dashed: true,
        ),
      ],
    );
    if (res == null || !mounted) return;
    setState(() => _issue = res);
  }

  // ── Talon olish ───────────────────────────────────────────────────

  Future<void> _getTicket(AppState app, ReceptionWindow? window) async {
    if (!_ready) return;
    // Ekran uzoq ochiq turgan bo'lsa oyna yopilib qolgan bo'lishi mumkin —
    // tugma holatiga ishonmasdan, yuborish oldidan qayta tekshiramiz.
    if (_blockedBy(window, DateTime.now())) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t.queueWindowClosed(_nextOpeningLabel(app, window!)))),
      );
      return;
    }
    final point = _point!;
    final dir = _direction!;
    final int? issueId = (_issue != null && _issue! >= 0) ? dir.issues[_issue!].id : null;

    setState(() => _submitting = true);
    Ticket ticket;
    try {
      ticket = await _api.createTicket(
        receptionPointId: point.id,
        direction: dir,
        issueId: issueId,
        apiLang: app.apiLang,
        directionName: dir.name(app.lang),
        passportSeries: app.passport,
        citizenName: app.userName,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.isNetwork ? app.t.networkError : e.message)),
      );
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(app.t.networkError)),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    app.setTicket(ticket);
    // ADR-020 — chek QR ko'rsatilar ekan yorqinlik maksimal, yopilganda qaytadi.
    QrBrightness.boost();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TicketSheet(ticket: ticket, receptionName: point.name(app.lang)),
    ).whenComplete(QrBrightness.restore);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;

    // Navbat oynasi — tanlangan manzilning shaxsiy qabul jadvalidagi yozuvi.
    // Yozuv bo'lmasa (hozir — Prezident Xalq qabulxonasi) cheklov yo'q.
    final schedule = context.watch<ContentStore>().receptionSchedule;
    final window = _point == null
        ? null
        : ReceptionWindow.forTarget(schedule, _point!.target, lang);
    final now = DateTime.now();
    final blocked = _blockedBy(window, now);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            children: [
              FadeSlideIn(
                child: ScreenHeader(
                  title: t.getTitle,
                  subtitle: t.queueFlowHint,
                  icon: Icons.confirmation_number_outlined,
                ),
              ),
              if (_offline) ...[
                const SizedBox(height: 12),
                _OfflineBanner(text: t.offlineDemo),
              ],
              if (window != null) ...[
                const SizedBox(height: 12),
                _WindowBanner(
                  open: !blocked,
                  title: t.queueWindowTitle,
                  schedule: t.queueWindowSchedule(window.dayLabel, window.timeLabel),
                  status: blocked
                      ? t.queueWindowClosed(_nextOpeningLabel(app, window))
                      : t.queueWindowOpen,
                ),
              ],
              const SizedBox(height: 22),

              if (_loading)
                ...List.generate(
                  3,
                  (_) => const Padding(padding: EdgeInsets.only(bottom: 12), child: _SkeletonTile()),
                )
              else ...[
                // ── 1-qadam (bir nechta manzil bo'lsa) ──
                if (_showPointStep) ...[
                  FadeSlideIn(
                    begin: const Offset(0, 16),
                    child: StepCard(
                      step: _stepNo(0),
                      label: t.receptionLabel,
                      value: _point?.name(lang),
                      hint: t.selectHint,
                      icon: Icons.account_balance_outlined,
                      badge: _point?.ticketPrefix == null ? null : '${_point!.ticketPrefix}-001',
                      onTap: () => _pickPoint(app),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                // ── 2-qadam ──
                FadeSlideIn(
                  delay: const Duration(milliseconds: 70),
                  begin: const Offset(0, 16),
                  child: StepCard(
                    step: _stepNo(1),
                    label: t.directionLabel,
                    value: _direction?.name(lang),
                    hint: t.selectHint,
                    icon: Icons.list_alt_outlined,
                    enabled: _point != null,
                    onTap: () => _pickDirection(app),
                  ),
                ),
                const SizedBox(height: 12),
                // ── 3-qadam (yo'nalishda masala bo'lsa) ──
                if (_direction == null || _direction!.issues.isNotEmpty)
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    begin: const Offset(0, 16),
                    child: StepCard(
                      step: _stepNo(2),
                      label: t.issueLabel,
                      value: _issueLabel,
                      hint: t.selectHint,
                      icon: Icons.help_outline,
                      enabled: _direction != null && _direction!.issues.isNotEmpty,
                      onTap: () => _pickIssue(app),
                    ),
                  ),
              ],
            ],
          ),
        ),
        // ── Pastki amal paneli — tugma doim ko'rinib turadi ──
        _actionBar(app, window, blocked),
      ],
    );
  }

  Widget _actionBar(AppState app, ReceptionWindow? window, bool blocked) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: FilledButton.icon(
        onPressed:
            (_ready && !_submitting && !blocked) ? () => _getTicket(app, window) : null,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        icon: _submitting
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.confirmation_number_outlined, size: 20),
        label: Text(app.t.getTicketBtn, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// Yordamchi widgetlar
// ════════════════════════════════════════════════════════════════════
class _OfflineBanner extends StatelessWidget {
  final String text;
  const _OfflineBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    const amber = Color(0xFFE0A81E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(color: amber.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 16, color: amber),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: amber, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

/// Hokim qabuli navbat oynasi — jadval + hozirgi holat.
///
/// Yopiq bo'lsa sariq (ogohlantirish), ochiq bo'lsa yashil (tasdiq) —
/// fuqaro tugma nega o'chiqligini **darhol** tushunishi kerak.
class _WindowBanner extends StatelessWidget {
  final bool open;
  final String title;
  final String schedule;
  final String status;

  const _WindowBanner({
    required this.open,
    required this.title,
    required this.schedule,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final color = open ? const Color(0xFF1E8E5F) : const Color(0xFFD79412);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(open ? Icons.event_available : Icons.schedule, size: 19, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
                const SizedBox(height: 4),
                Text(schedule, style: const TextStyle(fontSize: 12.5, height: 1.35)),
                const SizedBox(height: 2),
                Text(status,
                    style: const TextStyle(fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 78,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(13))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 90, height: 10, color: scheme.surfaceContainerLow),
                const SizedBox(height: 8),
                Container(width: 150, height: 12, color: scheme.surfaceContainerLow),
              ],
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }
}

/// Olingan talon (chek uslubi + QR).
class _TicketSheet extends StatelessWidget {
  final Ticket ticket;
  final String? receptionName;
  const _TicketSheet({required this.ticket, this.receptionName});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final wait = ticket.estimatedWaitMinutes;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 18),
            Icon(Icons.check_circle, color: scheme.primary, size: 48),
            const SizedBox(height: 10),
            Text(t.yourTicket, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            if (receptionName != null) ...[
              const SizedBox(height: 4),
              Text(receptionName!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.primary)),
            ],
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [scheme.primary, scheme.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(t.ticketNumber, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.85, end: 1),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                    child: Text(ticket.number,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 46, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  ),
                  const SizedBox(height: 14),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 150),
                    begin: const Offset(0, 14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                      child: QrImageView(
                        data: ticket.qrToken ?? ticket.number,
                        size: 128,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(t.qrHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
                  const SizedBox(height: 14),
                  Container(height: 1, color: Colors.white.withValues(alpha: 0.25)),
                  const SizedBox(height: 14),
                  Row(children: [
                    _stat(t.direction, ticket.directionName),
                    _stat(t.room, ticket.room),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    _stat(t.peopleAhead, '${ticket.position} ${t.people}'),
                    _stat(t.estimatedTime, wait != null ? '~ $wait ${t.waitMinutes}' : '—'),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(t.ticketSaved,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6), height: 1.35)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(t.ok)),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
