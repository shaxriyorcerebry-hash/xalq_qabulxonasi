import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/auth_api.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../data/app_data.dart';
import '../splash/medal.dart';
import '../widgets/animations.dart';
import 'auth/register_screen.dart';
import 'status_check/status_check_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _passport = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  String? _passwordError;
  bool _obscure = true;

  @override
  void dispose() {
    _passport.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _busy = false;

  /// Kirish: **passport seriyasi + parol** — ikkalasi ham **serverda**
  /// tekshiriladi (identifikator 2026-07-30 dan JSHSHIR emas, passport).
  ///
  /// Ilgari parol faqat shu qurilmada saqlanardi, ya'ni boshqa telefondan
  /// parolsiz kirish mumkin edi. Endi parol serverga yuboriladi va noto'g'ri
  /// bo'lsa server `401` qaytaradi.
  ///
  /// Qurilmadagi nusxa saqlanib qoladi — u faqat ilovani qayta ochishda
  /// tezkor qulf sifatida ishlaydi (offline tekshiruv).
  Future<void> _continue(AppState app) async {
    final t = app.t;
    final passport = Validators.normalizePassport(_passport.text);
    final pass = _password.text;
    setState(() {
      // Faqat format tekshiriladi — hujjatning haqiqiyligi serverda.
      _error = Validators.isValidPassport(passport) ? null : t.passportFormatInvalid;
      _passwordError = pass.length >= AuthApi.minPasswordLength ? null : t.passwordTooShort;
    });
    if (_error != null || _passwordError != null) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await AuthApi().login(passport, password: pass);
      if (!mounted) return;
      // Server tasdiqladi — parolning lokal nusxasi yangilanadi.
      await app.setPassword(pass);
      if (!mounted) return;
      app.login(passport: r.passportSeries ?? passport, name: r.name, token: r.accessToken, refreshToken: r.refreshToken);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // Parol xatosi maydon ostida, qolganlari umumiy xato satrida.
        if (e.statusCode == 401) {
          _passwordError = t.passwordWrong;
          _error = null;
        } else {
          _error = switch (e) {
            ApiException(isRateLimited: true) => t.rateLimited,
            ApiException(isNotFound: true) => t.notRegistered,
            // Server 422 da aniq sabab yozadi — uni o'zgartirmasdan ko'rsatamiz.
            ApiException(statusCode: 422, :final message) =>
              message.isEmpty ? t.passportCheckFailed : message,
            // Server javobi kelmadi — internet muammosi (server xatosi emas).
            ApiException(isNetwork: true) => t.connectionSlow,
            _ => t.networkError,
          };
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = t.networkError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final isDark = app.isDark;
    // Klaviatura ochilganda logotip bloki butunlay yashiriladi — aks holda
    // kirish paneliga joy yetmay, ekran pastidan toshib ketardi.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      // ⚡ Fon **statik** gradient: ilgari doimiy animatsiya edi va klaviatura
      // ochilishi/yopilishi paytida ham har kadrda qayta chizilardi.
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [AppColors.navyDeep, AppColors.darkBg]
                : AppGradients.brand,
          ),
        ),
        child: SafeArea(
          // Klaviatura **yopiq** bo'lganda hamma narsa bitta ekranga sig'adi —
          // scroll ko'rinmaydi. Klaviatura ochilganda logotip bloki olib
          // qo'yiladi va panel kerak bo'lsa scroll qiladi (toshib ketmaydi).
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
              if (!keyboardOpen) Expanded(
                // Logotip **aniq** nuqtada: foydalanish mumkin bo'lgan
                // balandlikning `Medal.loginTopFraction` ulushida. Splash
                // chiqish animatsiyasi medalni aynan shu nuqtaga olib keladi.
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        0, constraints.maxHeight * Medal.loginTopFraction, 0, 16),
                    // Joy tor bo'lsa (kichik ekran / klaviatura) blok
                    // proporsional kichrayadi — overflow bo'lmaydi.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Splash yakunidagi medal — login'da ham aynan shu
                          // logotip, aynan shu o'lcham va joyda. Kirish
                          // animatsiyasi **yo'q**: splash logoni allaqachon shu
                          // nuqtaga olib kelgan, shuning uchun u tepadan
                          // tushmasligi yoki sakramasligi kerak.
                          // Suzish animatsiyasi olib tashlandi — logotip
                          // doimiy qayta chizilmaydi (smooth kirish uchun).
                          const Medal(size: Medal.loginSize),
                          const SizedBox(height: 12),
                          Text(
                            AppConfig.orgShort,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              t.orgFullName,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12, height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Panel `Flexible` — klaviatura ochilganda qolgan joyni oladi
              // va ichida scroll qiladi; yopiq bo'lganda o'z balandligida
              // pastga yopishib turadi.
              Flexible(
                child: FadeSlideIn(
                delay: const Duration(milliseconds: 180),
                // Splash logotipni yuqoriga uzatgach, kirish paneli pastdan
                // ko'tariladi — o'tish yagona harakat bo'lib ko'rinadi.
                begin: const Offset(0, 140),
                duration: const Duration(milliseconds: 620),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.loginWelcome, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(
                        t.loginSubtitle,
                        style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6)),
                      ),
                      const SizedBox(height: 16),
                      Text(t.passportLabel, style: _labelStyle(scheme)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _passport,
                        // Seriya harf bilan boshlanadi — raqamli klaviatura emas.
                        textCapitalization: TextCapitalization.characters,
                        maxLength: AuthApi.passportLength,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp('[A-Za-zА-Яа-я0-9]')),
                          UpperCaseFormatter(),
                        ],
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: t.passportHint,
                          prefixIcon: const Icon(Icons.badge_outlined),
                          errorText: _error,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(t.passwordLabel, style: _labelStyle(scheme)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _password,
                        obscureText: _obscure,
                        onChanged: (_) {
                          if (_passwordError != null) setState(() => _passwordError = null);
                        },
                        decoration: InputDecoration(
                          hintText: t.passwordHint,
                          prefixIcon: const Icon(Icons.lock_outline),
                          errorText: _passwordError,
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        onSubmitted: (_) => _continue(app),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _busy ? null : () => _continue(app),
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                              )
                            : const Icon(Icons.arrow_forward, size: 20),
                        label: Text(t.continueBtn),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const StatusCheckScreen()),
                          ),
                          icon: const Icon(Icons.travel_explore_outlined, size: 18),
                          label: Text(t.statusCheckTitle),
                        ),
                      ),
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(t.noAccount, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6))),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const RegisterScreen()),
                              ),
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
                              child: Text(t.register, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ],
                    ),
                  ),
                ),
              ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _labelStyle(ColorScheme scheme) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface.withValues(alpha: 0.8),
      );
}
