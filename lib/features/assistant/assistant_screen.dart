import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../state/finance_store.dart';

/// Ready-made questions, so a user never faces an empty text box.
final assistantSuggestions = [
  tx('How can I save more money?'),
  tx('How much can I spend each day?'),
  tx('Where is my money going?'),
  tx('Give me 3 tips for this month'),
];

class _Turn {
  _Turn(this.fromUser, this.text, {this.failed = false});
  final bool fromUser;
  final String text;
  final bool failed;
}

/// Chat with the money assistant. The server adds the user's own monthly
/// figures, so answers refer to their real spending.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, required this.store});
  final FinanceStore store;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _turns = <_Turn>[];
  bool _waiting = false;
  String? _lastQuestion;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || _waiting) return;
    final language = context.language.code;
    final failedText = context.tr(
      'The assistant could not answer right now. Please try again.',
    );
    // Earlier successful turns give the assistant the conversation so far.
    final history = [
      for (final t in _turns.where((t) => !t.failed))
        {'role': t.fromUser ? 'user' : 'assistant', 'text': t.text},
    ];
    setState(() {
      _turns.removeWhere((t) => t.failed);
      _turns.add(_Turn(true, text));
      _waiting = true;
      _lastQuestion = text;
      _input.clear();
    });
    _scrollToEnd();
    String reply;
    var failed = false;
    try {
      reply = await widget.store.askAssistant(
        text,
        language: language,
        history: history.length > 8
            ? history.sublist(history.length - 8)
            : history,
      );
    } on ApiException catch (e) {
      reply = mounted ? context.tr(e.message) : e.message;
      failed = true;
    } catch (_) {
      reply = failedText;
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _turns.add(_Turn(false, reply, failed: failed));
      _waiting = false;
    });
    SemanticsService.sendAnnouncement(
      View.of(context),
      reply,
      Directionality.of(context),
    );
    _scrollToEnd();
  }

  void _retry() {
    final question = _lastQuestion;
    if (question == null) return;
    setState(() {
      // Drop the failed answer and the question; _ask adds the question again.
      _turns.removeWhere((t) => t.failed);
      if (_turns.isNotEmpty && _turns.last.fromUser) _turns.removeLast();
    });
    _ask(question);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Ask Copilot'))),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(
                Design.pagePadding,
                8,
                Design.pagePadding,
                16,
              ),
              children: [
                _Intro(),
                const SizedBox(height: 16),
                if (_turns.isEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in assistantSuggestions)
                        ActionChip(
                          avatar: const Icon(
                            Icons.auto_awesome_outlined,
                            size: 18,
                          ),
                          label: Text(context.tr(s)),
                          onPressed: () => _ask(context.tr(s)),
                        ),
                    ],
                  ),
                for (final turn in _turns) _Bubble(turn: turn, onRetry: _retry),
                if (_waiting) const _Thinking(),
              ],
            ),
          ),
          _Composer(
            controller: _input,
            enabled: !_waiting,
            onSend: () => _ask(_input.text),
          ),
        ],
      ),
    ),
  );
}

class _Intro extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          backgroundColor: context.accent.withValues(alpha: .12),
          foregroundColor: context.accent,
          child: const Icon(Icons.auto_awesome_rounded),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Your money helper'),
                style: context.type.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  'Ask about saving, daily spending or where your money goes. Answers use this month’s totals from your account.',
                ),
                style: context.type.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  'General tips only, not professional financial advice. Your name and email are never shared.',
                ),
                style: context.type.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.turn, required this.onRetry});
  final _Turn turn;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final mine = turn.fromUser;
    final background = mine
        ? context.accent
        : turn.failed
        ? context.colors.errorContainer
        : context.colors.surface;
    final foreground = mine
        ? context.colors.onPrimary
        : turn.failed
        ? context.colors.onErrorContainer
        : context.colors.onSurface;
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .82,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(20),
            topEnd: const Radius.circular(20),
            bottomStart: Radius.circular(mine ? 20 : 6),
            bottomEnd: Radius.circular(mine ? 6 : 20),
          ).resolve(Directionality.of(context)),
          border: mine
              ? null
              : Border.all(color: context.colors.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (turn.failed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 20,
                  color: foreground,
                  semanticLabel: context.tr('Error'),
                ),
              ),
            SelectableText(
              turn.text,
              style: context.type.bodyLarge?.copyWith(color: foreground),
            ),
            if (turn.failed)
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.tr('Try again')),
                style: TextButton.styleFrom(
                  foregroundColor: foreground,
                  minimumSize: const Size(48, 48),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking();
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Text(
            context.tr('Copilot is thinking…'),
            style: context.type.bodyMedium,
          ),
        ],
      ),
    ),
  );
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Design.pagePadding,
      8,
      Design.pagePadding,
      12,
    ),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('assistant-input'),
            controller: controller,
            enabled: enabled,
            minLines: 1,
            maxLines: 4,
            maxLength: 500,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => onSend(),
            decoration: InputDecoration(
              hintText: context.tr('Ask about your money…'),
              counterText: '',
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          key: const ValueKey('assistant-send'),
          tooltip: context.tr('Send'),
          onPressed: enabled ? onSend : null,
          icon: const Icon(Icons.send_rounded),
          style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
        ),
      ],
    ),
  );
}

/// Dashboard entry point for the assistant.
class AskCopilotCard extends StatelessWidget {
  const AskCopilotCard({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    key: const ValueKey('ask-copilot-card'),
    onTap: onTap,
    padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
    child: Row(
      children: [
        CircleAvatar(
          backgroundColor: context.accent.withValues(alpha: .12),
          foregroundColor: context.accent,
          child: const Icon(Icons.auto_awesome_rounded),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('Ask Copilot'), style: context.type.titleMedium),
              const SizedBox(height: 2),
              Text(
                context.tr('Get saving tips based on your spending'),
                style: context.type.bodySmall,
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: context.muted),
      ],
    ),
  );
}
