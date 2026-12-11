import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/api/api_client.dart';
import '../../core/services/finance_repository.dart';
import '../../core/services/voice_input.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../state/finance_store.dart';

/// Speech recognition language for each app language.
const speechLocales = {
  'en': 'en_US',
  'ur': 'ur_PK',
  'ar': 'ar_SA',
  'es': 'es_ES',
};

enum _Stage { idle, listening, thinking }

/// "Say it instead": the user speaks a transaction ("450 for lunch today"),
/// the server turns it into a draft and the form is filled for review.
class VoiceEntryCard extends StatefulWidget {
  const VoiceEntryCard({
    super.key,
    required this.store,
    required this.onDraft,
    this.listen = listenOnce,
    this.stop = stopListening,
  });
  final FinanceStore store;
  final ValueChanged<TransactionDraft> onDraft;
  final VoiceListener listen;
  final Future<void> Function() stop;

  @override
  State<VoiceEntryCard> createState() => _VoiceEntryCardState();
}

class _VoiceEntryCardState extends State<VoiceEntryCard> {
  _Stage _stage = _Stage.idle;
  String _words = '';
  String? _error;
  AppLanguage? _speechLanguage;

  AppLanguage get _language => _speechLanguage ?? context.language;

  Future<void> _start() async {
    if (_stage == _Stage.listening) {
      await widget.stop();
      return;
    }
    if (_stage != _Stage.idle) return;
    setState(() {
      _stage = _Stage.listening;
      _words = '';
      _error = null;
    });
    try {
      final heard = await widget.listen(
        speechLocales[_language.code] ?? 'en_US',
        (words) {
          if (mounted) setState(() => _words = words);
        },
      );
      if (!mounted) return;
      if (heard == null || heard.trim().isEmpty) {
        _fail(context.tr('Nothing was heard. Tap the microphone and speak.'));
        return;
      }
      setState(() {
        _words = heard;
        _stage = _Stage.thinking;
      });
      final draft = await widget.store.parseTransaction(heard);
      if (!mounted) return;
      setState(() => _stage = _Stage.idle);
      widget.onDraft(draft);
      _announce(context.tr('Form filled. Check the details, then tap Save.'));
    } on ApiException catch (e) {
      if (mounted) _fail(context.tr(e.message));
    } catch (_) {
      if (mounted) {
        _fail(
          context.tr(
            'Could not hear that. Check the microphone and try again.',
          ),
        );
      }
    }
  }

  void _fail(String message) {
    setState(() {
      _stage = _Stage.idle;
      _error = message;
    });
    _announce(message);
  }

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  @override
  Widget build(BuildContext context) {
    final listening = _stage == _Stage.listening;
    final thinking = _stage == _Stage.thinking;
    final title = listening
        ? context.tr('Listening…')
        : thinking
        ? context.tr('Understanding…')
        : context.tr('Say it instead');
    final detail = _words.isNotEmpty && _error == null
        ? '“$_words”'
        : _error ?? context.tr('Try: “I spent 450 on lunch today”');

    return SurfaceCard(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 12),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: listening
                ? context.tr('Stop listening')
                : context.tr('Speak a transaction'),
            excludeSemantics: true,
            child: InkWell(
              key: const ValueKey('voice-mic'),
              onTap: thinking ? null : _start,
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: listening ? Colors.red.shade600 : context.accent,
                  boxShadow: listening
                      ? [
                          BoxShadow(
                            color: Colors.red.withValues(alpha: .35),
                            blurRadius: 16,
                            spreadRadius: 3,
                          ),
                        ]
                      : null,
                ),
                child: thinking
                    ? const Padding(
                        padding: EdgeInsets.all(15),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        listening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    key: const ValueKey('voice-detail'),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.bodySmall?.copyWith(
                      color: _error != null ? context.colors.error : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<AppLanguage>(
            key: const ValueKey('voice-language'),
            enabled: _stage == _Stage.idle,
            tooltip: context.tr('Speech language'),
            initialValue: _language,
            onSelected: (language) =>
                setState(() => _speechLanguage = language),
            itemBuilder: (_) => [
              for (final language in AppLanguage.values)
                PopupMenuItem(
                  value: language,
                  child: Text(language.nativeName),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.translate_rounded,
                    size: 16,
                    color: context.accent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _language.nativeName,
                    style: TextStyle(fontSize: 12, color: context.accent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
