import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/auth_api.dart';
import '../../api/geo_api.dart';
import '../../core/app_state.dart';
import '../../core/validators.dart';

/// Ro'yxatdan o'tish — **3 bosqich**, faqat serverga ketadigan maydonlar:
///  1. Shaxsiy ma'lumot + parol — **passport seriyasi** · familiya · ism ·
///     **tug'ilgan sana** · telefon (ixtiyoriy) · parol
///  2. Yashash manzili — **jonli geo API** (`/geo/regions`, `/geo/districts`)
///  3. Tasdiqlash → `/auth/register` → darhol JWT (OTP yo'q)
///
/// ⚠️ **Tug'ilgan sana nega qaytdi (2026-07-30):** identifikator JSHSHIR'dan
/// **passport seriyasiga** o'tdi. JSHSHIR ichida tug'ilgan sana kodlangan edi
/// va server uni o'zi ajratardi; passport seriyasida bunday ma'lumot **yo'q**,
/// shuning uchun sana endi fuqarodan so'raladi.
///
/// Passport seriyasi 1-bosqichda **serverda** tekshiriladi
/// (`POST /auth/passport/validate`) — band ekani ham shu yerda aniqlanadi.
///
/// Online murojaat register'da tanlangan **tumanga** yo'naltiriladi.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _stepCount = 3;
  final _page = PageController();
  int _step = 0;

  // 1-bosqich — shaxsiy ma'lumot + parol
  final _passport = TextEditingController();
  final _birth = TextEditingController();
  final _lastName = TextEditingController();
  final _firstName = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  String? _passportErr;
  String? _birthErr;
  String? _nameErr;
  String? _phoneErr;
  String? _passErr;
  bool _obscure = true;

  // 2-bosqich — manzil (jonli)
  final _geo = GeoApi();
  List<GeoPlace> _regions = const [];
  List<GeoPlace> _districts = const [];
  GeoPlace? _region;
  GeoPlace? _district;
  bool _loadingRegions = false;
  bool _loadingDistricts = false;
  String? _geoErr;

  bool _submitting = false;

  /// Passport seriyasi serverda tekshirilmoqda (1-bosqich).
  bool _checkingPassport = false;

  /// Server tasdiqlagan passport — shu qiymat o'zgarsa qayta tekshiriladi.
  String? _verifiedPassport;

  /// Serverga yuboriladigan to'liq ism — «Familiya Ism».
  String get _fullName => [
        _lastName.text.trim(),
        _firstName.text.trim(),
      ].where((p) => p.isNotEmpty).join(' ');

  @override
  void dispose() {
    _page.dispose();
    _passport.dispose();
    _birth.dispose();
    _lastName.dispose();
    _firstName.dispose();
    _phone.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  // ── Bosqich navigatsiyasi ─────────────────────────────────────────
  void _goTo(int step) {
    setState(() => _step = step);
    _page.animateToPage(step, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  bool _canAdvance() {
    switch (_step) {
      case 0:
        return Validators.isValidPassport(Validators.normalizePassport(_passport.text)) &&
            _lastName.text.trim().length >= 2 &&
            _firstName.text.trim().length >= 2 &&
            // Server to'liq ism uchun eng kam uzunlikni talab qiladi.
            _fullName.length >= AuthApi.minNameLength &&
            parseBirthDate(_birth.text) != null &&
            (_phone.text.trim().isEmpty || Validators.isValidPhone(_phone.text.trim())) &&
            _pass.text.length >= AuthApi.minPasswordLength &&
            _pass.text == _pass2.text;
      case 1:
        return _region != null && _district != null;
      default:
        return true;
    }
  }

  /// Passport seriyasini **serverda** tekshiradi
  /// (`POST /auth/passport/validate`).
  ///
  /// Bu 1-bosqichda qilinadi: format yoki hujjat noto'g'ri bo'lsa, fuqaro
  /// barcha bosqichlarni to'ldirib bo'lgach emas, **darhol** biladi. Band
  /// passport ham shu yerda aniqlanadi.
  ///
  /// `true` — davom etsa bo'ladi.
  Future<bool> _verifyPassport(AppState app) async {
    final series = Validators.normalizePassport(_passport.text);
    if (_verifiedPassport == series) return true; // allaqachon tasdiqlangan

    setState(() {
      _checkingPassport = true;
      _passportErr = null;
    });
    try {
      final check = await AuthApi().validatePassport(series);
      if (!mounted) return false;
      setState(() => _checkingPassport = false);

      if (!check.valid) {
        setState(() => _passportErr = app.t.passportCheckFailed);
        return false;
      }
      if (check.alreadyRegistered) {
        _showAlreadyRegistered(app);
        return false;
      }
      setState(() => _verifiedPassport = series);
      return true;
    } on ApiException catch (e) {
      if (!mounted) return false;
      setState(() {
        _checkingPassport = false;
        // Server aniq sabab yozadi — uni o'zgartirmasdan ko'rsatamiz.
        _passportErr = switch (e) {
          ApiException(isRateLimited: true) => app.t.rateLimited,
          ApiException(isNetwork: true) => app.t.connectionSlow,
          ApiException(statusCode: 422, :final message) => message,
          _ => app.t.networkError,
        };
      });
      return false;
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _checkingPassport = false;
        _passportErr = app.t.networkError;
      });
      return false;
    }
  }

  Future<void> _next(AppState app) async {
    // Xatolarni bosqichdan chiqishda ko'rsatamiz — yozayotganda bezovta qilmaydi.
    if (_step == 0) {
      final phone = _phone.text.trim();
      setState(() {
        _passportErr = Validators.isValidPassport(Validators.normalizePassport(_passport.text))
            ? null
            : app.t.passportFormatInvalid;
        _nameErr = (_lastName.text.trim().length >= 2 &&
                _firstName.text.trim().length >= 2 &&
                _fullName.length >= AuthApi.minNameLength)
            ? null
            : app.t.nameRequired;
        _birthErr = parseBirthDate(_birth.text) == null ? app.t.birthDateInvalid : null;
        _phoneErr = (phone.isEmpty || Validators.isValidPhone(phone)) ? null : app.t.phoneInvalid;
        _passErr = _pass.text.length < AuthApi.minPasswordLength
            ? app.t.passwordTooShort
            : (_pass.text != _pass2.text ? app.t.passwordMismatch : null);
      });
      if (_passportErr != null ||
          _nameErr != null ||
          _birthErr != null ||
          _phoneErr != null ||
          _passErr != null) {
        return;
      }
      // Format to'g'ri — endi passportni serverda tekshiramiz.
      if (!await _verifyPassport(app)) return;
    }
    if (_step < _stepCount - 1) {
      _goTo(_step + 1);
      if (_step == 1 && _regions.isEmpty) _loadRegions(app);
    } else {
      _submit(app);
    }
  }

  Future<void> _showAlreadyRegistered(AppState app) async {
    final t = app.t;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.alreadyRegTitle),
        content: Text(t.alreadyRegBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.goToLogin)),
        ],
      ),
    );
    if (go == true && mounted) Navigator.pop(context); // login sahifasiga qaytamiz
  }

  // ── 3-bosqich: jonli geo ──────────────────────────────────────────
  Future<void> _loadRegions(AppState app) async {
    setState(() {
      _loadingRegions = true;
      _geoErr = null;
    });
    try {
      final r = await _geo.regions();
      if (!mounted) return;
      setState(() {
        _regions = r;
        _loadingRegions = false;
        // Bitta viloyat bo'lsa avtomatik tanlaymiz.
        if (r.length == 1) {
          _region = r.first;
          _loadDistricts(r.first.id);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingRegions = false;
        _geoErr = app.t.geoLoadError;
      });
    }
  }

  Future<void> _loadDistricts(int regionId) async {
    setState(() {
      _loadingDistricts = true;
      _districts = const [];
      _district = null;
    });
    try {
      final d = await _geo.districts(regionId);
      if (!mounted) return;
      setState(() {
        _districts = d;
        _loadingDistricts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingDistricts = false;
        _geoErr = context.read<AppState>().t.geoLoadError;
      });
    }
  }

  // ── Yakuniy bosqich: yuborish ─────────────────────────────────────
  Future<void> _submit(AppState app) async {
    final t = app.t;
    final series = Validators.normalizePassport(_passport.text);
    setState(() => _submitting = true);
    try {
      final r = await AuthApi().register(
        passportSeries: series,
        name: _fullName,
        // Parol endi **serverda** saqlanadi (2026-07-27 qarori).
        password: _pass.text,
        // Passport seriyasida sana kodlanmagan — fuqaro kiritgani yuboriladi.
        birthDate: parseBirthDate(_birth.text),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        regionId: _region!.id,
        districtId: _district!.id,
        preferredLanguage: app.apiLang,
      );
      // Ilova qulfi paroli shu qurilmada saqlanadi.
      await app.setPassword(_pass.text);
      if (!mounted) return;
      app.login(passport: series, name: r.name ?? _fullName, token: r.accessToken, refreshToken: r.refreshToken);
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      if (e.statusCode == 409) {
        // Passport band — ehtimol oldingi urinish serverga yetib borgan.
        _showAlreadyRegistered(app);
      } else {
        _snack(switch (e) {
          ApiException(isRateLimited: true) => t.rateLimited,
          // Server javobi umuman kelmadi — internet muammosi.
          ApiException(isNetwork: true) => t.connectionSlow,
          // 422 da server aynan nima noto'g'ri ekanini yozadi.
          ApiException(statusCode: 422, :final message) =>
            message.isEmpty ? t.validationFailed : message,
          ApiException(statusCode: final c) when c != null && c >= 500 => t.serverError,
          _ => t.networkError,
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack(t.networkError);
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final titles = [t.stepPersonal, t.stepAddress, t.stepConfirm];

    return Scaffold(
      appBar: AppBar(
        title: Text(t.registerTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _step == 0 ? () => Navigator.pop(context) : () => _goTo(_step - 1),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _Stepper(step: _step, total: _stepCount, title: titles[_step], stepOf: t.stepOf(_step + 1, _stepCount)),
            Expanded(
              child: PageView(
                controller: _page,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _stepPersonal(app),
                  _stepAddress(app),
                  _stepConfirm(app),
                ],
              ),
            ),
            _bottomBar(app),
          ],
        ),
      ),
    );
  }

  // ── 1-bosqich UI: shaxsiy ma'lumot (qo'lda) ───────────────────────
  Widget _stepPersonal(AppState app) {
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        Text(t.personalStepHint, style: TextStyle(fontSize: 13.5, height: 1.4, color: scheme.onSurface.withValues(alpha: 0.7))),
        const SizedBox(height: 18),

        _label(t.passportLabel),
        TextField(
          controller: _passport,
          textCapitalization: TextCapitalization.characters,
          maxLength: AuthApi.passportLength,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[A-Za-zА-Яа-я0-9]')),
            UpperCaseFormatter(),
          ],
          onChanged: (_) {
            if (_passportErr != null) setState(() => _passportErr = null);
            setState(() {}); // «Davom etish» tugmasi holati yangilansin
          },
          decoration: InputDecoration(
            counterText: '',
            hintText: t.passportHint,
            prefixIcon: const Icon(Icons.badge_outlined),
            errorText: _passportErr,
          ),
        ),
        const SizedBox(height: 16),

        _label(t.lastName),
        TextField(
          controller: _lastName,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) {
            if (_nameErr != null) setState(() => _nameErr = null);
            setState(() {});
          },
          decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline)),
        ),
        const SizedBox(height: 12),

        _label(t.firstName),
        TextField(
          controller: _firstName,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) {
            if (_nameErr != null) setState(() => _nameErr = null);
            setState(() {});
          },
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.person_outline),
            errorText: _nameErr,
          ),
        ),
        const SizedBox(height: 12),

        // Tug'ilgan sana — passport seriyasida kodlanmagan, shuning uchun
        // fuqarodan so'raladi (JSHSHIR davrida server o'zi ajratardi).
        _label(t.birthLabel),
        TextField(
          controller: _birth,
          keyboardType: TextInputType.number,
          maxLength: 10,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
            _DateTextFormatter(),
          ],
          onChanged: (_) {
            if (_birthErr != null) setState(() => _birthErr = null);
            setState(() {});
          },
          decoration: InputDecoration(
            counterText: '',
            hintText: t.birthHint,
            prefixIcon: const Icon(Icons.cake_outlined),
            errorText: _birthErr,
          ),
        ),
        const SizedBox(height: 12),

        _label(t.phoneOptionalLabel),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          onChanged: (_) {
            if (_phoneErr != null) setState(() => _phoneErr = null);
            setState(() {});
          },
          decoration: InputDecoration(hintText: t.phoneHint, prefixIcon: const Icon(Icons.phone_outlined), errorText: _phoneErr),
        ),
        const SizedBox(height: 20),

        // Ilova qulfi paroli — qurilmada saqlanadi (serverga yuborilmaydi).
        _label(t.passwordLabel),
        TextField(
          controller: _pass,
          obscureText: _obscure,
          onChanged: (_) {
            if (_passErr != null) setState(() => _passErr = null);
            setState(() {});
          },
          decoration: InputDecoration(
            hintText: t.passwordHint,
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _pass2,
          obscureText: _obscure,
          onChanged: (_) {
            if (_passErr != null) setState(() => _passErr = null);
            setState(() {});
          },
          decoration: InputDecoration(
            hintText: t.passwordRepeat,
            prefixIcon: const Icon(Icons.lock_reset_outlined),
            errorText: _passErr,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t.passwordHintLocal,
          style: TextStyle(fontSize: 11.5, height: 1.35, color: scheme.onSurface.withValues(alpha: 0.55)),
        ),
      ],
    );
  }

  // ── 3-bosqich UI ──────────────────────────────────────────────────
  Widget _stepAddress(AppState app) {
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;

    if (_geoErr != null && _regions.isEmpty) {
      return _geoErrorView(app);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            Icon(Icons.info_outline, size: 20, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(t.geoRoutingNote, style: TextStyle(fontSize: 12.8, height: 1.35, color: scheme.onSurface.withValues(alpha: 0.8)))),
          ]),
        ),
        const SizedBox(height: 18),
        _label(t.regionLabel),
        _loadingRegions
            ? const _FieldLoader()
            : DropdownButtonFormField<GeoPlace>(
                initialValue: _region,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.map_outlined)),
                hint: Text(t.selectHint),
                items: _regions.map((r) => DropdownMenuItem(value: r, child: Text(r.label(lang), overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _region = v);
                  _loadDistricts(v.id);
                },
              ),
        const SizedBox(height: 16),
        _label(t.districtLabel),
        _loadingDistricts
            ? const _FieldLoader()
            : DropdownButtonFormField<GeoPlace>(
                initialValue: _district,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.location_city_outlined)),
                hint: Text(t.selectHint),
                items: _districts.map((d) => DropdownMenuItem(value: d, child: Text(d.label(lang), overflow: TextOverflow.ellipsis))).toList(),
                onChanged: _districts.isEmpty ? null : (v) => setState(() => _district = v),
              ),
      ],
    );
  }

  Widget _geoErrorView(AppState app) {
    final t = app.t;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded, size: 48, color: Theme.of(context).colorScheme.error.withValues(alpha: 0.7)),
          const SizedBox(height: 14),
          Text(t.geoLoadError, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.4)),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: () => _loadRegions(app), icon: const Icon(Icons.refresh), label: Text(t.retry)),
        ]),
      ),
    );
  }

  // ── 4-bosqich UI (tasdiqlash) ─────────────────────────────────────
  Widget _stepConfirm(AppState app) {
    final t = app.t;
    final lang = app.lang;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        Text(t.reviewTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        _reviewRow(Icons.badge_outlined, t.passportLabel, Validators.normalizePassport(_passport.text)),
        _reviewRow(Icons.person_outline, t.fioLabel, _fullName),
        _reviewRow(Icons.cake_outlined, t.birthLabel, _birth.text.trim().isEmpty ? '—' : _birth.text.trim()),
        _reviewRow(Icons.phone_outlined, t.phoneOptionalLabel, _phone.text.trim().isEmpty ? '—' : _phone.text.trim()),
        _reviewRow(Icons.map_outlined, t.regionLabel, _region?.label(lang) ?? '—'),
        _reviewRow(Icons.location_city_outlined, t.districtLabel, _district?.label(lang) ?? '—'),
      ],
    );
  }

  Widget _reviewRow(IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: scheme.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.55))),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  // ── Pastki tugma paneli ───────────────────────────────────────────
  Widget _bottomBar(AppState app) {
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final isLast = _step == _stepCount - 1;
    final busy = _submitting || _checkingPassport;
    final enabled = _canAdvance() && !busy;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -3))],
      ),
      child: Row(children: [
        if (_step > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: busy ? null : () => _goTo(_step - 1),
              child: Text(t.back),
            ),
          ),
        if (_step > 0) const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: enabled ? () => _next(app) : null,
            icon: busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : Icon(isLast ? Icons.check_rounded : Icons.arrow_forward, size: 20),
            label: Text(isLast ? t.submitRegister : t.continueBtn),
          ),
        ),
      ]),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 2),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}


/// Yuqoridagi bosqich indikatori — to'ldirilgan chiziqlar + sarlavha + "1 / 4".
class _Stepper extends StatelessWidget {
  final int step;
  final int total;
  final String title;
  final String stepOf;
  const _Stepper({required this.step, required this.total, required this.title, required this.stepOf});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(total, (i) {
              final done = i <= step;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 5,
                  margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: done ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(stepOf, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface.withValues(alpha: 0.5))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dropdown yuklanayotganda o'rniga ko'rsatiladigan skeleton.
class _FieldLoader extends StatelessWidget {
  const _FieldLoader();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(children: [
        const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
        const SizedBox(width: 14),
        Text(context.read<AppState>().t.loading, style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6))),
      ]),
    );
  }
}

/// `dd.mm.yyyy` matnini sanaga aylantiradi.
///
/// `null` — format noto'g'ri **yoki** sana mavjud emas. `DateTime` konstruktori
/// oshib ketgan qiymatni jimgina siljitadi (`31.02.2000` → 2-mart), shuning
/// uchun natija qayta solishtiriladi.
///
/// Kelajakdagi sana va 1900 dan oldingi yil ham rad etiladi — bular aniq
/// xato kiritish (server ham bunday sanani foydali deb hisoblamaydi).
DateTime? parseBirthDate(String raw) {
  final m = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$').firstMatch(raw.trim());
  if (m == null) return null;

  final day = int.parse(m.group(1)!);
  final month = int.parse(m.group(2)!);
  final year = int.parse(m.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;

  final d = DateTime(year, month, day);
  if (d.year != year || d.month != month || d.day != day) return null; // 31.02 kabi
  if (year < 1900 || d.isAfter(DateTime.now())) return null;
  return d;
}

/// Sana maydoniga nuqtalarni **avtomatik** qo'yadi: `01012000` → `01.01.2000`.
///
/// Loyihada `flutter_localizations` yo'q, shuning uchun `showDatePicker`
/// ochilmaydi — sana qo'lda kiritiladi va formatlash shu yerda bo'ladi.
class _DateTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // O'chirayotganda aralashmaymiz — aks holda nuqta qayta paydo bo'lib,
    // kursor orqaga tepadi.
    if (newValue.text.length < oldValue.text.length) return newValue;

    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final buf = StringBuffer();
    for (var i = 0; i < digits.length && i < 8; i++) {
      if (i == 2 || i == 4) buf.write('.');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
