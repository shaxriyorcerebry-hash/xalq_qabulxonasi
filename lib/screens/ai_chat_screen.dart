import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../data/app_data.dart';
import '../models/models.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMsg> _messages = [];
  bool _thinking = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _thinking) return;
    final app = context.read<AppState>();
    setState(() {
      _messages.add(ChatMsg(fromUser: true, text: trimmed));
      _thinking = true;
      _controller.clear();
    });
    _jump();
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final reply = AiResponder.answer(trimmed, app.lang);
    setState(() {
      _messages.add(ChatMsg(fromUser: false, text: reply));
      _thinking = false;
    });
    _jump();
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 80,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = app.t;
    final lang = app.lang;
    final scheme = Theme.of(context).colorScheme;
    final chips = AppData.chips[lang]!;

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            children: [
              // Boshlang'ich AI xabari
              _Bubble(fromUser: false, text: t.aiGreeting),
              if (_messages.isEmpty) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    t.aiSuggestions,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: scheme.onSurface.withValues(alpha: 0.6)),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: chips.map((c) {
                    return ActionChip(
                      label: Text(c, style: const TextStyle(fontSize: 12.5)),
                      onPressed: () => _send(c),
                      side: BorderSide(color: scheme.outlineVariant),
                      backgroundColor: scheme.surface,
                    );
                  }).toList(),
                ),
              ],
              ..._messages.map((m) => Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _Bubble(fromUser: m.fromUser, text: m.text),
                  )),
              if (_thinking)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _ThinkingBubble(label: t.aiThinking),
                ),
            ],
          ),
        ),
        // ── Kiritish paneli ──
        Container(
          padding: EdgeInsets.fromLTRB(12, 8, 12, MediaQuery.of(context).padding.bottom + 8),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _send,
                  decoration: InputDecoration(
                    hintText: t.aiInputHint,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  child: const Padding(
                    padding: EdgeInsets.all(13),
                    child: Icon(Icons.send_rounded, color: Colors.white, size: 22),
                  ),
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
  final bool fromUser;
  final String text;
  const _Bubble({required this.fromUser, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: fromUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!fromUser) ...[
          CircleAvatar(
            radius: 15,
            backgroundColor: scheme.primary.withValues(alpha: 0.12),
            child: Icon(Icons.smart_toy, size: 17, color: scheme.primary),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Container(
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
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: fromUser ? Colors.white : scheme.onSurface,
              ),
            ),
          ),
        ),
      ],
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
        CircleAvatar(
          radius: 15,
          backgroundColor: scheme.primary.withValues(alpha: 0.12),
          child: Icon(Icons.smart_toy, size: 17, color: scheme.primary),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
              ),
              const SizedBox(width: 10),
              Text(label, style: TextStyle(fontSize: 13, color: scheme.onSurface.withValues(alpha: 0.6))),
            ],
          ),
        ),
      ],
    );
  }
}
