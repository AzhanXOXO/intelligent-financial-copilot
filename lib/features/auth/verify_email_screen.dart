import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../state/finance_store.dart';
import 'auth_widgets.dart';

/// Enter the 6-digit code that was emailed after sign up (or after signing in
/// to an account that was never verified).
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.store,
    required this.email,
  });
  final FinanceStore store;
  final String email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _code = TextEditingController();
  bool _checking = false;
  bool _sending = false;
  String? _error;
  int _wait = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _wait = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _wait--);
      if (_wait <= 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (_checking) return;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = context.tr('Enter the 6-digit code.'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      await widget.store.verifyEmail(widget.email, code);
      if (mounted && widget.store.authenticated) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = context.tr(e.message));
        _code.clear();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    if (_sending || _wait > 0) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.store.resendCode(widget.email);
      if (!mounted) return;
      _code.clear();
      _startTimer();
      showAppMessage(context, context.tr('A new code is on its way.'));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = context.tr(e.message));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    back: true,
    title: context.tr('Check your email'),
    subtitle: context.tr('We sent a 6-digit code to {email}.', {
      'email': widget.email,
    }),
    form: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('otp-field'),
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          textAlign: TextAlign.center,
          // Digits read left to right in every language.
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w600,
            letterSpacing: 12,
          ),
          decoration: InputDecoration(
            labelText: context.tr('Verification code'),
            hintText: '······',
            counterText: '',
            errorText: _error,
            errorMaxLines: 3,
            prefixIcon: const Icon(Icons.mark_email_read_outlined),
          ),
          onChanged: (value) {
            if (_error != null) setState(() => _error = null);
            if (value.length == 6) _verify();
          },
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 10),
        Text(
          context.tr(
            'The code expires in 10 minutes. Check Spam if you do not see it.',
          ),
          style: context.type.bodySmall,
        ),
        const SizedBox(height: 22),
        if (_checking) const LinearProgressIndicator(),
        PremiumButton(
          key: const ValueKey('verify-button'),
          onPressed: _verify,
          label: _checking
              ? context.tr('Checking…')
              : context.tr('Verify email'),
          icon: Icons.verified_outlined,
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          key: const ValueKey('resend-code'),
          onPressed: _wait > 0 || _sending ? null : _resend,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(
            _wait > 0
                ? context.tr('Resend code in {seconds}s', {'seconds': _wait})
                : context.tr('Resend code'),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Wrong email? Go back')),
        ),
      ],
    ),
  );
}
