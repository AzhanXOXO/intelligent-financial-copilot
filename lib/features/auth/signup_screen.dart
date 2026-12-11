import 'package:flutter/material.dart';

import '../../core/services/finance_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../state/finance_store.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../l10n/l10n.dart';
import 'auth_widgets.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, required this.store});
  final FinanceStore store;
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _signup() async {
    if (_saving) return;
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.store.register(_name.text, _email.text, _password.text);
      if (mounted && widget.store.authenticated) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      }
    } on VerificationRequired catch (e) {
      if (mounted) {
        Navigator.pushNamed(context, '/verify-email', arguments: e.email);
      }
    } catch (e) {
      if (mounted) showAppMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    back: true,
    title: context.tr('Start with clarity.'),
    subtitle: context.tr(
      'Create your account and make room for your financial goals.',
    ),
    form: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            validator: (v) => (v?.trim().length ?? 0) < 2
                ? context.tr('Enter your full name')
                : null,
            decoration: InputDecoration(
              labelText: context.tr('Full name'),
              prefixIcon: const Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: emailValidator(context),
            decoration: InputDecoration(
              labelText: context.tr('Email'),
              prefixIcon: const Icon(Icons.mail_outline),
            ),
          ),
          const SizedBox(height: 16),
          PasswordField(controller: _password),
          const SizedBox(height: 10),
          _PasswordStrength(controller: _password),
          const SizedBox(height: 16),
          PasswordField(
            controller: _confirm,
            label: context.tr('Confirm password'),
            textInputAction: TextInputAction.done,
            validator: (v) => v == _password.text && (v?.isNotEmpty ?? false)
                ? null
                : context.tr('Passwords must match'),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([_password, _confirm]),
            builder: (context, _) => MotionSize(
              duration: Motion.duration(context, Motion.standard),
              alignment: Alignment.topCenter,
              child: _confirm.text.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: 10,
                        start: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _confirm.text == _password.text
                                ? Icons.check_circle_outline_rounded
                                : Icons.more_horiz_rounded,
                            size: 16,
                            color: _confirm.text == _password.text
                                ? (context.isDark
                                      ? AppColors.mint
                                      : const Color(0xFF1A7F69))
                                : context.muted,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              _confirm.text == _password.text
                                  ? context.tr(
                                      'Passwords match. You’re all set.',
                                    )
                                  : context.tr(
                                      'Keep typing to match your password.',
                                    ),
                              style: context.type.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),
          if (_saving) const LinearProgressIndicator(),
          PremiumButton(
            onPressed: _signup,
            label: _saving
                ? context.tr('Creating account…')
                : context.tr('Sign up'),
          ),
          const SizedBox(height: 16),
          GoogleSignInButton(store: widget.store),
          const SizedBox(height: 16),
          Text(
            context.tr('Your finances are saved to your personal account.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: controller,
    builder: (context, value, _) {
      final text = value.text;
      var strength = text.isEmpty ? 0 : 1;
      if (text.length >= 8) strength = 2;
      if (text.length >= 8 && RegExp(r'[0-9]').hasMatch(text)) strength = 3;
      if (text.length >= 12 && RegExp(r'[^a-zA-Z0-9]').hasMatch(text)) {
        strength = 4;
      }
      final label = switch (strength) {
        0 => context.tr('At least 8 characters · Strength preview'),
        1 => context.tr('Keep going · At least 8 characters'),
        2 => context.tr('Good start · Try adding a number'),
        3 => context.tr('Looking good · Longer is stronger'),
        _ => context.tr('Strong password'),
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var index = 0; index < 4; index++)
                Expanded(
                  child: AnimatedContainer(
                    duration: Motion.duration(context, Motion.standard),
                    height: 4,
                    margin: EdgeInsetsDirectional.only(end: index == 3 ? 0 : 5),
                    decoration: BoxDecoration(
                      color: index < strength
                          ? (strength == 4 ? AppColors.mint : context.accent)
                          : context.colors.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          AnimatedSwitcher(
            duration: Motion.duration(context, Motion.quick),
            child: Align(
              key: ValueKey(strength),
              alignment: AlignmentDirectional.centerStart,
              child: Text(label, style: context.type.bodySmall),
            ),
          ),
        ],
      );
    },
  );
}
