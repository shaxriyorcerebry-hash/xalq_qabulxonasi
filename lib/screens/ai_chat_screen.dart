import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/ai_api.dart';
import '../core/app_state.dart';
import '../data/app_data.dart';
import '../data/info_data.dart';
import '../models/models.dart';
import '../widgets/animations.dart';
import 'ai_voice_sheet.dart';
import 'ariza/ariza_screen.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _api = AiApi();
  final List<ChatMsg> _messages = [];
  bool _thinking = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _thinking) return;
    final app = context.read<AppState>();
    setState(() {
      _messages.add(ChatMsg(fromUser: true, text: trimmed));
      _thinking = true;
      _controller.clear();
    });
    _jump();

    ChatMsg reply;
    try {
      // Online Gemini (lex.uz RAG).
      final ans = await _api.ask(
        message: trimmed,
        apiLang: app.apiLang,
        sessionId: app.aiSessionId,
        history: _messages.where((m) => m.text.isNotEmpty).toList(),
      );
      app.aiSessionId = ans.sessionId ?? app.aiSessionId;
      reply = ChatMsg(fromUser: false, text: ans.answer, answer: ans);
    } catch (_) {
      // Tarmoq yo'q → offline fallback (so'z-mosligi).
      reply = ChatMsg(fromUser: false, text: AiResponder.answer(trimmed, app.lang));
    }
    if (!mounted) return;
    setState(() {
      _messages.add(reply);
      _thinking = false;
    });
    _jump();
  }

  /// Ovozli suhbat — Gemini Live. Yopilgach transkript chatga qo'shiladi,
  /// shunda foydalanuvchi aytilganlarni keyin ham o'qiy oladi.
  Future<void> _openVoice() async {
    final turns = await AiVoiceSheet.show(context);
    if (!mounted || turns == null || turns.isEmpty) return;
    setState(() {
      _messages.addAll(
        turns.map((v) => ChatMsg(fromUser: v.fromUser, text: v.text)),
      );
    });
    _jump();
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 120, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  String _lastQuestion() {
    for (final m in _messages.reversed) {
      if (m.fromUser) return m.text;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;
    final chips = InfoData.chips[lang]!;

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            children: [
              _Bubble(msg: ChatMsg(fromUser: false, text: t.aiGreeting), onAriza: null),
              if (_messages.isEmpty) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(t.aiSuggestions, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: scheme.onSurface.withValues(alpha: 0.6))),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // Tayyor savollar — ketma-ket (stagger) kirish animatsiyasi.
                    for (var i = 0; i < chips.length; i++)
                      FadeSlideIn(
                        delay: Duration(milliseconds: i * 50),
                        duration: const Duration(milliseconds: 300),
                        begin: const Offset(0, 14),
                        child: ActionChip(
                          label: Text(chips[i], style: const TextStyle(fontSize: 12.5)),
                          onPressed: () => _send(chips[i]),
                          side: BorderSide(color: scheme.outlineVariant),
                          backgroundColor: scheme.surface,
                        ),
                      ),
                  ],
                ),
              ],
              // Har bir xabar pufakchasi — yumshoq fade + siljish bilan kiradi
              // (key tufayli faqat yangi xabar animatsiya qilinadi).
              for (var i = 0; i < _messages.length; i++)
                FadeSlideIn(
                  key: ValueKey('msg_$i'),
                  begin: const Offset(0, 14),
                  duration: const Duration(milliseconds: 300),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _Bubble(
                      msg: _messages[i],
                      onAriza: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ArizaScreen(prefillQuestion: _lastQuestion(), aiSolution: _messages[i].text),
                      )),
                    ),
                  ),
                ),
              if (_thinking)
                FadeSlideIn(
                  key: const ValueKey('thinking'),
                  begin: const Offset(0, 14),
                  duration: const Duration(milliseconds: 300),
                  child: Padding(padding: const EdgeInsets.only(top: 12), child: _ThinkingBubble(label: t.aiThinking)),
                ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(12, 8, 12, MediaQuery.of(context).padding.bottom + 8),
          decoration: BoxDecoration(color: scheme.surface, border: Border(top: BorderSide(color: scheme.outlineVariant))),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _send,
                  decoration: InputDecoration(hintText: t.aiInputHint, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
                ),
              ),
              const SizedBox(width: 8),
              // Ovozli suhbat — Gemini o'z ovozi bilan javob beradi.
              Material(
                color: scheme.secondary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _openVoice,
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Icon(Icons.mic_rounded, color: scheme.secondary, size: 22),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _send(_controller.text),
                  child: const Padding(padding: EdgeInsets.all(13), child: Icon(Icons.send_rounded, color: Colors.white, size: 22)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMsg msg;
  final VoidCallback? onAriza;
  const _Bubble({required this.msg, this.onAriza});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final scheme = Theme.of(context).colorScheme;
    final fromUser = msg.fromUser;
    final ans = msg.answer;

    return Row(
      mainAxisAlignment: fromUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!fromUser) ...[
          CircleAvatar(radius: 15, backgroundColor: scheme.primary.withValues(alpha: 0.12), child: Icon(Icons.smart_toy, size: 17, color: scheme.primary)),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: fromUser ? scheme.primary : scheme.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(fromUser ? 16 : 4),
                    bottomRight: Radius.circular(fromUser ? 4 : 16),
                  ),
                  border: fromUser ? null : Border.all(color: scheme.outlineVariant),
                ),
                child: Text(msg.text, style: TextStyle(fontSize: 14, height: 1.4, color: fromUser ? Colors.white : scheme.onSurface)),
              ),
              if (ans != null) ...[
                // Manbalar
                if (ans.citations.isNotEmpty) _Citations(citations: ans.citations, label: t.aiSources),
                // Yo'naltirish → ariza
                if (ans.routing.shouldRoute && onAriza != null) ...[
                  const SizedBox(height: 8),
                  _RouteCard(reason: ans.routing.directionName ?? t.aiRouteHint, btn: t.aiRouteBtn, onTap: onAriza!),
                ],
                // Disclaimer
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 13, color: scheme.onSurface.withValues(alpha: 0.4)),
                    const SizedBox(width: 5),
                    Flexible(child: Text(ans.disclaimer ?? t.aiDisclaimer, style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: scheme.onSurface.withValues(alpha: 0.45)))),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Citations extends StatelessWidget {
  final List<Citation> citations;
  final String label;
  const _Citations({required this.citations, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_outlined, size: 14, color: scheme.primary),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: scheme.primary)),
            ],
          ),
          const SizedBox(height: 6),
          ...citations.map((c) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    if (c.snippet.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(c.snippet, style: TextStyle(fontSize: 12, height: 1.35, color: scheme.onSurface.withValues(alpha: 0.7))),
                    ],
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  final String reason;
  final String btn;
  final VoidCallback onTap;
  const _RouteCard({required this.reason, required this.btn, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.secondary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.support_agent, size: 16, color: scheme.secondary),
              const SizedBox(width: 8),
              Flexible(child: Text(reason, style: TextStyle(fontSize: 12.5, color: scheme.onSurface.withValues(alpha: 0.8)))),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onTap,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(42), backgroundColor: scheme.secondary),
              icon: const Icon(Icons.edit_note, size: 18),
              label: Text(btn),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  final String label;
  const _ThinkingBubble({required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        CircleAvatar(radius: 15, backgroundColor: scheme.primary.withValues(alpha: 0.12), child: Icon(Icons.smart_toy, size: 17, color: scheme.primary)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary)),
              const SizedBox(width: 10),
              Text(label, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6))),
            ],
          ),
        ),
      ],
    );
  }
}
