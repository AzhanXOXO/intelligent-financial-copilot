import 'package:flutter/material.dart';

import '../../core/api/server_address.dart';
import '../../core/services/finance_repository.dart';
import '../../core/theme/app_theme.dart';
import '../settings/server_settings_dialog.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';
import 'auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});
  final FinanceStore store;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _opening = false;
  bool _accountDetails = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    if (_opening) return;
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _opening = true);
    try {
      await widget.store.login(_email.text, _password.text);
      if (!mounted) return;
      if (widget.store.authenticated) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      }
    } on VerificationRequired catch (e) {
      if (mounted) {
        Navigator.pushNamed(context, '/verify-email', arguments: e.email);
      }
    } catch (e) {
      if (mounted) showAppMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  // Password reset by email is not offered, so explain what the user can do
  // instead of leaving the link as a dead end.
  Future<void> _showSignInHelp() => showCopilotDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(Icons.help_outline_rounded, color: context.accent),
      title: Text(context.tr('Trouble signing in?')),
      content: Text(
        context.tr(
          '• Check that your email is spelled correctly.\n'
          '• Passwords are case-sensitive. Tap the eye icon to see what you typed.\n'
          '• Forgot your password? Email reset is not available yet. Ask the '
          'app administrator to reset it, or create a new account.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            Navigator.pushNamed(this.context, '/signup');
          },
          child: Text(context.tr('Create account')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Try again')),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AuthLayout(
    title: context.tr('Welcome back.'),
    subtitle: context.tr('A calmer place for your everyday money.'),
    preview: const AuthFeatureCarousel(),
    form: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          PasswordField(
            controller: _password,
            textInputAction: TextInputAction.done,
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _showSignInHelp,
              child: Text(context.tr('Need help signing in?')),
            ),
          ),
          AnimatedSwitcher(
            duration: Motion.duration(context, Motion.quick),
            child: _opening
                ? Container(
                    key: const ValueKey('opening'),
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 9),
                        Flexible(
                          child: Text(context.tr('Opening your overview…')),
                        ),
                      ],
                    ),
                  )
                : PremiumButton(
                    key: const ValueKey('login'),
                    onPressed: _enter,
                    label: context.tr('Login'),
                  ),
          ),
          const SizedBox(height: 16),
          GoogleSignInButton(store: widget.store),
          const SizedBox(height: 12),
          PressDepth(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/signup'),
              icon: const Icon(Icons.explore_outlined, size: 19),
              label: Text(context.tr('Create an account')),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(context.tr('New to Copilot?')),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/signup'),
                child: Text(context.tr('Sign up')),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: () => setState(() => _accountDetails = !_accountDetails),
            icon: AnimatedRotation(
              turns: _accountDetails ? .5 : 0,
              duration: Motion.duration(context, Motion.quick),
              child: const Icon(Icons.expand_more_rounded, size: 18),
            ),
            label: Text(
              context.tr('About your account'),
              style: const TextStyle(fontSize: 12),
            ),
          ),
          MotionSize(
            duration: Motion.duration(context, Motion.standard),
            child: _accountDetails
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      context.tr(
                        'Sign in to view your saved finances. Your account, transactions, and budgets stay available when you return.',
                      ),
                      textAlign: TextAlign.center,
                      style: context.type.bodySmall,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          TextButton.icon(
            key: const ValueKey('login-server-settings'),
            onPressed: () async {
              await showServerSettings(context, widget.store);
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.dns_outlined, size: 18),
            label: Text(
              context.tr('Server: {server} · Change', {
                'server': serverLabel(widget.store.serverAddress),
              }),
            ),
          ),
        ],
      ),
    ),
  );
}
