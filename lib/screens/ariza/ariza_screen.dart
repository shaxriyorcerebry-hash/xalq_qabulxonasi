import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/applications_api.dart';
import '../../core/app_state.dart';
import '../../widgets/animations.dart';
import '../../widgets/common.dart';

class ArizaScreen extends StatefulWidget {
  /// AI suhbatdan avto-to'ldirish uchun (ixtiyoriy).
  final String? prefillQuestion;
  final String? aiSolution;
  const ArizaScreen({super.key, this.prefillQuestion, this.aiSolution});

  @override
  State<ArizaScreen> createState() => _ArizaScreenState();
}

class _ArizaScreenState extends State<ArizaScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _queueNumber = TextEditingController();
  late final TextEditingController _question = TextEditingController(text: widget.prefillQuestion ?? '');
  final _api = ApplicationsApi();

  bool _sending = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _queueNumber.dispose();
    _question.dispose();
    super.dispose();
  }

  Future<void> _submit(AppState app) async {
    final t = app.t;
    if (_firstName.text.trim().isEmpty || _lastName.text.trim().isEmpty) {
      setState(() => _error = t.fillRequired);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _api.submit(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        queueNumber: _queueNumber.text.trim().isEmpty ? null : _queueNumber.text.trim(),
        question: _question.text.trim(),
        aiSolution: widget.aiSolution,
        apiLang: app.apiLang,
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _done = true;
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
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(t.arizaTitle)),
      body: SafeArea(
        child: _done
            ? _SuccessView(message: t.arizaSuccess, onClose: () => Navigator.pop(context))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  ScreenHeader(title: t.arizaTitle, subtitle: t.arizaSubtitle, icon: Icons.edit_note),
                  const SizedBox(height: 20),
                  // Forma maydonlari — ketma-ket (stagger) kirish animatsiyasi.
                  _staggered(0, _field(t.firstName, _firstName, Icons.person_outline)),
                  const SizedBox(height: 14),
                  _staggered(1, _field(t.lastName, _lastName, Icons.badge_outlined)),
                  const SizedBox(height: 14),
                  _staggered(2, _field(t.queueNumberOptional, _queueNumber, Icons.confirmation_number_outlined)),
                  const SizedBox(height: 14),
                  _staggered(3, _field(t.problemLabel, _question, Icons.chat_outlined, maxLines: 4)),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: scheme.error, fontSize: 13)),
                  ],
                  const SizedBox(height: 20),
                  _staggered(
                    4,
                    FilledButton.icon(
                      onPressed: _sending ? null : () => _submit(app),
                      icon: _sending
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded, size: 20),
                      label: Text(t.submitBtn),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// Stagger yordamchisi — maydonlar `i * 70ms` kechikish bilan kiradi.
  Widget _staggered(int i, Widget child) {
    return FadeSlideIn(
      delay: Duration(milliseconds: i * 70),
      begin: const Offset(0, 16),
      duration: const Duration(milliseconds: 350),
      child: child,
    );
  }

  Widget _field(String label, TextEditingController c, IconData icon, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: c,
          maxLines: maxLines,
          decoration: InputDecoration(prefixIcon: maxLines == 1 ? Icon(icon) : null),
        ),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  final String message;
  final VoidCallback onClose;
  const _SuccessView({required this.message, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Check ikonka — elastik "pop" effekti bilan kattalashadi.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: Icon(Icons.check_circle, size: 72, color: scheme.primary),
          ),
          const SizedBox(height: 20),
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
            begin: const Offset(0, 16),
            duration: const Duration(milliseconds: 350),
            child: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4)),
          ),
          const SizedBox(height: 28),
          FadeSlideIn(
            delay: const Duration(milliseconds: 350),
            begin: const Offset(0, 16),
            duration: const Duration(milliseconds: 350),
            child: FilledButton(onPressed: onClose, child: Text(app.t.ok)),
          ),
        ],
      ),
    );
  }
}
