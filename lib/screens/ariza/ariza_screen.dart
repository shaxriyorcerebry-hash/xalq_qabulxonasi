import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/applications_api.dart';
import '../../api/queue_api.dart';
import '../../core/app_state.dart';
import '../../core/l10n.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/fx.dart';
import '../../widgets/common.dart';
import '../../widgets/picker_sheet.dart';
import '../../widgets/status_meta.dart';

/// ADR-018 dedup dialogidagi tanlov.
enum _DupChoice { confirm, createAnyway }

class ArizaScreen extends StatefulWidget {
  /// AI suhbatdan avto-to'ldirish uchun (ixtiyoriy).
  final String? prefillQuestion;
  final String? aiSolution;
  const ArizaScreen({super.key, this.prefillQuestion, this.aiSolution});

  @override
  State<ArizaScreen> createState() => _ArizaScreenState();
}

class _ArizaScreenState extends State<ArizaScreen> {
  final _api = ApplicationsApi();
  final _queueApi = QueueApi();

  /// Qabul manzillari va yo'nalishlar — jonli (`GET /kiosk/reception-points`,
  /// `GET /kiosk/directions`); tarmoq bo'lmasa lokal zaxira.
  List<ReceptionPoint> _points = const [];
  List<Direction> _directions = const [];
  bool _loadingRefs = true;

  ReceptionPoint? _point;
  Direction? _direction;

  /// `null` — tanlanmagan · `-1` — «Boshqa masala» (`issue_id` yuborilmaydi).
  int? _issue;

  final _subject = TextEditingController();
  late final TextEditingController _body = TextEditingController(text: widget.prefillQuestion ?? '');
  final List<String> _files = [];
  MurojaatPriority _priority = MurojaatPriority.normal;

  bool _sending = false;
  String? _number; // muvaffaqiyat — murojaat raqami
  String? _error;

  /// ADR-018 — yangi murojaat emas, mavjudini "+1 tasdiq" qilgan holat.
  bool _confirmedExisting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRefs());
  }

  /// Ma'lumotnomalar — qabul manzillari va yo'nalishlar (masalalari bilan).
  /// Tarmoq bo'lmasa lokal zaxira ishlatiladi, forma baribir ochiladi.
  Future<void> _loadRefs() async {
    try {
      final points = await _queueApi.getReceptionPoints();
      final dirs = await _queueApi.getDirections();
      if (!mounted) return;
      setState(() {
        _points = points.isEmpty ? AppData.receptionPoints : points;
        _directions = dirs.isEmpty ? AppData.directions : dirs;
        _loadingRefs = false;
        if (_points.length == 1) _point = _points.first;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _points = AppData.receptionPoints;
        _directions = AppData.directions;
        _loadingRefs = false;
      });
    }
  }

  // ── Modal tanlovlar ───────────────────────────────────────────────

  Future<void> _pickPoint(AppState app) async {
    final res = await PickerSheet.show<int>(
      context,
      title: app.t.arizaTargetTitle,
      subtitle: app.t.arizaTargetHint,
      items: [
        for (var i = 0; i < _points.length; i++)
          PickerItem(
            value: i,
            label: _points[i].name(app.lang),
            icon: _points[i].ticketPrefix == 'H' ? Icons.gavel_outlined : Icons.account_balance_outlined,
            selected: _point == _points[i],
          ),
      ],
    );
    if (res == null || !mounted) return;
    setState(() => _point = _points[res]);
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

  String? _issueLabel(AppState app) {
    final dir = _direction;
    if (dir == null) return null;
    if (_issue == -1) return app.t.otherIssue;
    if (_issue != null && _issue! >= 0) return dir.issues[_issue!].name(app.lang);
    return null;
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  /// Foto biriktirish — kamera yoki galereya. Fayl yo'llari saqlanadi va
  /// murojaat yaratilgach `POST /applications/{id}/attachments` ga yuklanadi.
  Future<void> _addFile(AppState app) async {
    final t = app.t;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(t.attachCamera),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(t.attachGallery),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      // Sifat/o'lcham cheklovi — backend limiti 10 MB.
      final picked = await ImagePicker().pickImage(source: source, maxWidth: 1920, imageQuality: 82);
      if (picked == null || !mounted) return;
      final size = await File(picked.path).length();
      if (size > 10 * 1024 * 1024) {
        setState(() => _error = t.fileTooLarge);
        return;
      }
      setState(() {
        _files.add(picked.path);
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = t.fileFailed);
    }
  }

  /// ADR-018 — dublikat topilganda fuqaroga tanlov beradi.
  /// `null` → dialog yopildi (bekor qilindi).
  Future<_DupChoice?> _askDuplicate(DuplicateHit dup, Tr t) {
    return showDialog<_DupChoice>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.merge_type, color: scheme.primary, size: 32),
          title: Text(t.dupTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.dupBody, style: const TextStyle(fontSize: 13.5, height: 1.4)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dup.number, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    if (dup.title.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(dup.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.how_to_reg, size: 15, color: scheme.primary),
                        const SizedBox(width: 5),
                        Text('${t.confirmationsLabel}: ${dup.confirmations}',
                            style: TextStyle(fontSize: 12, color: scheme.primary, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, _DupChoice.createAnyway),
              child: Text(t.dupCreateAnyway),
            ),
            FilledButton(
              onPressed: dup.alreadyConfirmed ? null : () => Navigator.pop(ctx, _DupChoice.confirm),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              child: Text(dup.alreadyConfirmed ? t.dupAlready : t.dupConfirmBtn),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit(AppState app) async {
    final t = app.t;
    // Backend eng kam uzunliklarni talab qiladi (422 `string_too_short`):
    // sarlavha ≥ 3, matn ≥ 5. Fuqaro serverga bormasdan tushunarli xato oladi.
    final title = _subject.text.trim();
    final bodyText = _body.text.trim();
    if (_point == null || _direction == null) {
      setState(() => _error = t.fillAllRequired);
      return;
    }
    if (title.length < 3) {
      setState(() => _error = t.titleTooShort);
      return;
    }
    if (bodyText.length < 5) {
      setState(() => _error = t.bodyTooShort);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      // ADR-018 — shu yo'nalish bo'yicha ochiq murojaat bormi? Bo'lsa fuqaroga
      // "+1 tasdiq" taklif qilinadi (yangi murojaat yaratilmaydi). Hudud
      // serverда profildan olinadi.
      final dup = await _api.checkDuplicate(directionId: _direction!.id);
      if (dup != null && mounted) {
        final choice = await _askDuplicate(dup, t);
        if (choice == _DupChoice.confirm) {
          final ok = await _api.confirm(dup.applicationId);
          if (!mounted) return;
          setState(() {
            _sending = false;
            _number = dup.number; // tasdiqlangan murojaat raqami ko'rsatiladi
            _confirmedExisting = true;
          });
          if (!ok) setState(() => _error = t.dupAlready);
          return;
        }
        if (choice == null) {
          // Fuqaro dialogni yopdi — yuborishni bekor qilamiz.
          if (mounted) setState(() => _sending = false);
          return;
        }
        // _DupChoice.createAnyway → oddiy yuborish davom etadi
      }

      final result = await _api.submit(
        directionId: _direction!.id,
        issueId: (_issue != null && _issue! >= 0) ? _direction!.issues[_issue!].id : null,
        receptionTarget: _point!.target,
        title: _subject.text.trim(),
        body: _body.text.trim(),
        priority: _priority.name,
        aiSolution: widget.aiSolution,
        apiLang: app.apiLang,
      );
      // Murojaat yaratilgach fayllar biriktiriladi (id shu yerдан keladi).
      if (result.id != null) {
        for (final path in _files) {
          await _api.uploadAttachment(result.id!, path);
        }
      }
      if (!mounted) return;
      setState(() {
        _sending = false;
        _number = result.number;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        // Xom JSON emas — fuqaroga tushunarli xabar.
        _error = e.statusCode == 422
            ? t.validationFailed
            : e.isUnauthorized
                ? t.sessionExpired
                : t.serverError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = t.networkError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    if (_number != null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.arizaTitle)),
        body: SafeArea(
          child: _SuccessView(
            number: _number!,
            confirmedExisting: _confirmedExisting,
            onClose: () => Navigator.pop(context),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.arizaTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            ScreenHeader(title: t.arizaTitle, subtitle: t.arizaSubtitle, icon: Icons.edit_note),
            const SizedBox(height: 20),

            // Hudud so'ralmaydi — murojaat register'da tanlangan yashash
            // tumaningizga (profildan) avtomatik yo'naltiriladi.
            _staggered(0, _RoutingNote(text: t.arizaRoutingNote)),
            const SizedBox(height: 14),

            // 1) Kimga? (reception_target)
            _staggered(0, StepCard(
              step: 1,
              label: t.arizaTargetLabel,
              value: _point?.name(lang),
              hint: t.selectHint,
              icon: Icons.account_balance_outlined,
              enabled: !_loadingRefs,
              onTap: () => _pickPoint(app),
            )),
            const SizedBox(height: 12),

            // 2) Yo'nalish
            _staggered(1, StepCard(
              step: 2,
              label: t.directionLabel,
              value: _direction?.name(lang),
              hint: t.selectHint,
              icon: Icons.list_alt_outlined,
              enabled: !_loadingRefs,
              onTap: () => _pickDirection(app),
            )),
            const SizedBox(height: 12),

            // 3) Masala (yo'nalishda bo'lsa)
            if (_direction == null || _direction!.issues.isNotEmpty) ...[
              _staggered(2, StepCard(
                step: 3,
                label: t.issueLabel,
                value: _issueLabel(app),
                hint: t.selectHint,
                icon: Icons.help_outline,
                enabled: _direction != null && _direction!.issues.isNotEmpty,
                onTap: () => _pickIssue(app),
              )),
              const SizedBox(height: 18),
            ],

            // 4) Mavzu + matn
            _staggered(4, _label(t.subjectLabel)),
            _staggered(4, TextField(controller: _subject, decoration: InputDecoration(hintText: t.subjectHint, prefixIcon: const Icon(Icons.title)))),
            const SizedBox(height: 14),
            _staggered(5, _label(t.detailsLabel)),
            _staggered(5, TextField(controller: _body, maxLines: 4, decoration: InputDecoration(hintText: t.detailsHint))),
            const SizedBox(height: 14),

            // 4) Fayl (demo)
            _staggered(6, _label(t.attachLabel)),
            _staggered(6, _FilesRow(files: _files, onAdd: () => _addFile(app), onRemove: (i) => setState(() => _files.removeAt(i)), addLabel: t.attachAdd)),
            const SizedBox(height: 14),

            // 5) Ustuvorlik
            _staggered(7, _label(t.priorityLabel)),
            _staggered(7, _PrioritySelector(value: _priority, t: t, onChanged: (p) => setState(() => _priority = p))),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: scheme.error, fontSize: 13)),
            ],
            const SizedBox(height: 22),
            _staggered(8, FilledButton.icon(
              onPressed: _sending ? null : () => _submit(app),
              icon: _sending
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, size: 20),
              label: Text(t.submitBtn),
            )),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  // 3D perspektiv stagger — maydonlar chuqurlikdan ko'tarilib kiradi.
  Widget _staggered(int i, Widget child) => Enter3D(
        delay: Duration(milliseconds: i * 55),
        duration: const Duration(milliseconds: 380),
        angle: 0.14,
        dy: 20,
        child: child,
      );
}

/// Murojaat qayerga ketishini tushuntiruvchi ma'lumot bloki — hudud
/// so'ralmagani sabab fuqaroda savol qolmasin.
class _RoutingNote extends StatelessWidget {
  final String text;
  const _RoutingNote({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 20, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12.5, height: 1.4, color: scheme.onSurface.withValues(alpha: 0.8)),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilesRow extends StatelessWidget {
  final List<String> files;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final String addLabel;
  const _FilesRow({required this.files, required this.onAdd, required this.onRemove, required this.addLabel});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Biriktirilgan rasmlar — kichik ko'rinish (thumbnail) bilan.
        ...files.asMap().entries.map((e) => Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(File(e.value), width: 76, height: 76, fit: BoxFit.cover),
                ),
                Positioned(
                  top: -6,
                  right: -6,
                  child: Material(
                    color: Theme.of(context).colorScheme.error,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => onRemove(e.key),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            )),
        OutlinedButton.icon(onPressed: onAdd, icon: const Icon(Icons.attach_file, size: 18), label: Text(addLabel)),
      ],
    );
  }
}

class _PrioritySelector extends StatelessWidget {
  final MurojaatPriority value;
  final Tr t;
  final ValueChanged<MurojaatPriority> onChanged;
  const _PrioritySelector({required this.value, required this.t, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Segment panel — chegarasiz; tanlangan band ustuvorlik rangida to'ladi.
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: MurojaatPriority.values.map((p) {
          final meta = StatusMeta.priority(p, t);
          final selected = p == value;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(p),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  color: selected ? meta.color : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(meta.icon, size: 15, color: selected ? Colors.white : meta.color),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        meta.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : scheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  final String number;
  final VoidCallback onClose;

  /// ADR-018 — yangi murojaat emas, mavjudini tasdiqlagan bo'lsa matn boshqacha.
  final bool confirmedExisting;

  const _SuccessView({required this.number, required this.onClose, this.confirmedExisting = false});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 3D ag'darilib kiruvchi belgi — gradientli halqa ichida
          FlipIn3D(
            duration: const Duration(milliseconds: 900),
            child: Container(
              width: 108,
              height: 108,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [scheme.primary, scheme.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.38),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(confirmedExisting ? Icons.how_to_reg : Icons.check_rounded,
                  size: 56, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            begin: const Offset(0, 16),
            duration: const Duration(milliseconds: 350),
            child: Column(
              children: [
                Text(confirmedExisting ? t.dupConfirmed : t.arizaSuccess,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4)),
                const SizedBox(height: 20),
                // "Chek" — murojaat raqami
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Text(t.yourAppealNumber, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
                      const SizedBox(height: 4),
                      Text(number, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: scheme.primary, letterSpacing: 0.5)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(t.receiptHint, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.6))),
              ],
            ),
          ),
          const SizedBox(height: 28),
          FadeSlideIn(
            delay: const Duration(milliseconds: 350),
            begin: const Offset(0, 16),
            duration: const Duration(milliseconds: 350),
            child: FilledButton(onPressed: onClose, child: Text(t.ok)),
          ),
        ],
      ),
    );
  }
}
