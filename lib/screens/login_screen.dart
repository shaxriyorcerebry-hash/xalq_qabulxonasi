import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/auth_api.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../data/app_data.dart';
import '../widgets/animations.dart';
import '../widgets/common.dart';
import '../widgets/fx.dart';
import 'auth/register_screen.dart';
import 'status_check/status_check_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _pinfl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinfl.dispose();
    super.dispose();
  }

  bool _busy = false;

  /// ADR-021 — faqat PINFL: `POST /auth/login {pinfl}` → JWT (OTP/parol yo'q).
  Future<void> _continue(AppState app) async {
    final t = app.t;
    final pinfl = _pinfl.text.trim();
    if (!Validators.isValidPinfl(pinfl)) {
      setState(() => _error = t.pinflChecksumInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await AuthApi().login(pinfl);
      if (!mounted) return;
      app.login(pinfl: r.pinfl ?? pinfl, name: r.name, token: r.accessToken, refreshToken: r.refreshToken);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.isRateLimited
            ? t.rateLimited
            : e.isNotFound
                ? t.notRegistered
                : e.statusCode == 422
                    ? t.pinflChecksumInvalid
                    : t.networkError;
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

    return Scaffold(
      // Fon — sekin "nafas oladigan" jonli gradient (fx.dart)
      body: AnimatedGradientBox(
        colorsA: isDark ? const [AppColors.navyDeep, AppColors.darkBg] : const [AppColors.navy, AppColors.blue],
        colorsB: isDark ? const [Color(0xFF0D2038), Color(0xFF101825)] : const [Color(0xFF123B72), Color(0xFF2F6FD0)],
        period: const Duration(seconds: 7),
        child: SafeArea(
          child: Column(
            children: [
              // Til almashtirgich bu yerdan olib tashlandi — u drawer'da.
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        const FadeSlideIn(
                          delay: Duration(milliseconds: 100),
                          begin: Offset(0, -16),
                          child: Floating(amplitude: 6, period: Duration(seconds: 4), child: BrandLogo(size: 88)),
                        ),
                        const SizedBox(height: 20),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 240),
                          child: Text(
                            AppConfig.orgShort,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FadeSlideIn(
                          delay: const Duration(milliseconds: 340),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              t.orgFullName,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5, height: 1.35),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              FadeSlideIn(
                delay: const Duration(milliseconds: 180),
                begin: const Offset(0, 60),
                duration: const Duration(milliseconds: 550),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.loginWelcome, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(
                        t.loginSubtitle,
                        style: TextStyle(fontSize: 13.5, color: scheme.onSurface.withValues(alpha: 0.6)),
                      ),
                      const SizedBox(height: 22),
                      Text(t.pinflLabel, style: _labelStyle(scheme)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _pinfl,
                        keyboardType: TextInputType.number,
                        maxLength: 14,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: t.pinflHint,
                          prefixIcon: const Icon(Icons.badge_outlined),
                          errorText: _error,
                        ),
                        onSubmitted: (_) => _continue(app),
                      ),
                      const SizedBox(height: 6),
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
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => app.loginAsGuest(),
                        icon: const Icon(Icons.person_outline, size: 20),
                        label: Text(t.guestBtn),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const StatusCheckScreen()),
                          ),
                          icon: const Icon(Icons.travel_explore_outlined, size: 18),
                          label: Text(t.statusCheckTitle),
                        ),
                      ),
                      const SizedBox(height: 4),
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
            ],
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
