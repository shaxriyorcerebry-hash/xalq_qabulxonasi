import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/applications_api.dart';
import '../../api/categories_api.dart';
import '../../core/app_state.dart';
import '../../core/l10n.dart';
import '../../data/app_data.dart';
import '../../models/models.dart';
import '../../widgets/animations.dart';
import '../../widgets/fx.dart';
import '../../widgets/common.dart';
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
  final _categoriesApi = CategoriesApi();

  /// Kategoriyalar — dastlab statik, `initState` da jonli (`GET /categories`)
  /// bilan almashtiriladi (xato bo'lsa statik qoladi).
  List<AppCategory> _categories = AppData.categories;

  AppCategory? _category;
  Region? _region;
  District? _district;
  String? _mahalla;
  final _subject = TextEditingController();
  late final TextEditingController _body = TextEditingController(text: widget.prefillQuestion ?? '');
  final List<String> _files = [];
  MurojaatPriority _priority = MurojaatPriority.normal;

  bool _sending = false;
  String? _number; // muvaffaqiyat — murojaat raqami
  String? _error;
  int _fileSeq = 0;

  /// ADR-018 — yangi murojaat emas, mavjudini "+1 tasdiq" qilgan holat.
  bool _confirmedExisting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCategories());
  }

  /// `GET /categories` — jonli ro'yxat. Tanlangan kategoriya id'si yangi
  /// ro'yxatda bo'lmasa tanlov tozalanadi (statik→jonli id formati farq qiladi).
  Future<void> _loadCategories() async {
    final app = context.read<AppState>();
    final list = await _categoriesApi.fetch(app.apiLang);
    if (!mounted) return;
    setState(() {
      _categories = list;
      if (_category != null && !list.any((c) => c.id == _category!.id)) {
        _category = null;
      }
    });
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  void _addFileDemo() {
    // DEMO: haqiqiy file_picker backend bilan birga ulanadi (TZ §10).
    setState(() {
      _fileSeq++;
      _files.add('hujjat_$_fileSeq.pdf');
    });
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
    if (_category == null || _region == null || _district == null || _subject.text.trim().isEmpty || _body.text.trim().isEmpty) {
      setState(() => _error = t.fillAllRequired);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      // ADR-018 — avval shu mahalla+kategoriya bo'yicha ochiq murojaat bormi?
      // Bo'lsa fuqaroga "+1 tasdiq" taklif qilinadi (yangi murojaat yaratilmaydi).
      final dup = await _api.checkDuplicate(
        categoryId: _category!.id,
        mahalla: _mahalla,
        district: _district!.name[Lang.uz]!,
      );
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

      final number = await _api.submit(
        categoryId: _category!.id,
        region: _region!.name[Lang.uz]!,
        district: _district!.name[Lang.uz]!,
        mahalla: _mahalla,
        title: _subject.text.trim(),
        body: _body.text.trim(),
        priority: _priority.name,
        attachments: _files,
        aiSolution: widget.aiSolution,
        apiLang: app.apiLang,
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _number = number;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = '$e';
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

    final districts = _region?.districts ?? const <District>[];
    final mahallas = _district?.mahallas ?? const <String>[];

    return Scaffold(
      appBar: AppBar(title: Text(t.arizaTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            ScreenHeader(title: t.arizaTitle, subtitle: t.arizaSubtitle, icon: Icons.edit_note),
            const SizedBox(height: 20),

            // 1) Kategoriya
            _staggered(0, _label(t.selectCategory)),
            _staggered(0, DropdownButtonFormField<AppCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined)),
              hint: Text(t.selectHint),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.name[lang] ?? c.name[Lang.uz]!, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v),
            )),
            const SizedBox(height: 14),

            // 2) Hudud kaskad
            _staggered(1, _label(t.regionLabel)),
            _staggered(1, DropdownButtonFormField<Region>(
              initialValue: _region,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.map_outlined)),
              hint: Text(t.selectHint),
              items: AppData.regions
                  .map((r) => DropdownMenuItem(value: r, child: Text(r.name[lang]!, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => setState(() {
                _region = v;
                _district = null;
                _mahalla = null;
              }),
            )),
            const SizedBox(height: 14),
            _staggered(2, _label(t.districtLabel)),
            _staggered(2, DropdownButtonFormField<District>(
              initialValue: _district,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.location_city_outlined)),
              hint: Text(t.selectHint),
              items: districts
                  .map((d) => DropdownMenuItem(value: d, child: Text(d.name[lang]!, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: districts.isEmpty
                  ? null
                  : (v) => setState(() {
                        _district = v;
                        _mahalla = null;
                      }),
            )),
            const SizedBox(height: 14),
            _staggered(3, _label(t.mahallaLabel)),
            _staggered(3, DropdownButtonFormField<String>(
              initialValue: _mahalla,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.holiday_village_outlined)),
              hint: Text(t.selectHint),
              items: mahallas.map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: mahallas.isEmpty ? null : (v) => setState(() => _mahalla = v),
            )),
            const SizedBox(height: 14),

            // 3) Mavzu + matn
            _staggered(4, _label(t.subjectLabel)),
            _staggered(4, TextField(controller: _subject, decoration: InputDecoration(hintText: t.subjectHint, prefixIcon: const Icon(Icons.title)))),
            const SizedBox(height: 14),
            _staggered(5, _label(t.detailsLabel)),
            _staggered(5, TextField(controller: _body, maxLines: 4, decoration: InputDecoration(hintText: t.detailsHint))),
            const SizedBox(height: 14),

            // 4) Fayl (demo)
            _staggered(6, _label('${t.attachLabel}  ${t.attachDemo}')),
            _staggered(6, _FilesRow(files: _files, onAdd: _addFileDemo, onRemove: (i) => setState(() => _files.removeAt(i)), addLabel: t.attachAdd)),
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
        ...files.asMap().entries.map((e) => Chip(
              avatar: const Icon(Icons.insert_drive_file_outlined, size: 18),
              label: Text(e.value),
              onDeleted: () => onRemove(e.key),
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
    return Row(
      children: MurojaatPriority.values.map((p) {
        final meta = StatusMeta.priority(p, t);
        final selected = p == value;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(meta.label, overflow: TextOverflow.ellipsis),
              avatar: Icon(meta.icon, size: 16, color: selected ? Colors.white : meta.color),
              selected: selected,
              selectedColor: meta.color,
              labelStyle: TextStyle(color: selected ? Colors.white : null, fontWeight: FontWeight.w600, fontSize: 12.5),
              onSelected: (_) => onChanged(p),
            ),
          ),
        );
      }).toList(),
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
