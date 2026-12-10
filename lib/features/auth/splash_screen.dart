import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api/server_address.dart';
import '../../core/theme/app_theme.dart';
import '../settings/server_settings_dialog.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.store});
  final FinanceStore store;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  String? _error;
  Future<void> _restore() async {
    setState(() => _error = null);
    try {
      final signedIn = await widget.store.restoreSession();
      if (mounted) {
        Navigator.pushReplacementNamed(context, signedIn ? '/home' : '/login');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = context.tr(
            'Unable to verify your session. Check Wi-Fi and XAMPP, then retry.',
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) _restore();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(.2, -.3),
          radius: 1.1,
          colors: context.isDark
              ? [const Color(0xFF332B53), AppColors.navy]
              : [const Color(0xFFEAE2FF), const Color(0xFFF8F8FC)],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: .65, end: 1),
                    duration: Motion.duration(
                      context,
                      const Duration(milliseconds: 1100),
                    ),
                    curve: Curves.easeOutBack,
                    builder: (_, value, child) => Transform.rotate(
                      angle: (1 - value) * -.2,
                      child: Transform.scale(scale: value, child: child),
                    ),
                    child: SizedBox(
                      width: 180,
                      height: 180,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          for (final size in [176.0, 137.0])
                            Container(
                              width: size,
                              height: size,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.accent.withValues(alpha: .1),
                                ),
                              ),
                            ),
                          const BrandMark(size: 84),
                          Positioned(
                            top: 9,
                            right: 34,
                            child: _Satellite(color: AppColors.gold, size: 11),
                          ),
                          Positioned(
                            bottom: 21,
                            left: 22,
                            child: _Satellite(color: AppColors.mint, size: 8),
                          ),
                          Positioned(
                            top: 46,
                            left: 4,
                            child: _Satellite(color: AppColors.coral, size: 6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Reveal(
                    delay: 160,
                    child: Text(
                      context.tr('Intelligent\nFinancial Copilot'),
                      textAlign: TextAlign.center,
                      style: context.type.headlineLarge,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Reveal(
                    delay: 300,
                    child: Text(
                      context.tr('A clearer view. A calmer everyday.'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: 52,
                    child: AnimatedProgress(
                      value: 1,
                      color: context.accent,
                      height: 3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_error != null) ...[
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text(
                      context.tr('Server: {server}', {
                        'server': serverLabel(widget.store.serverAddress),
                      }),
                      textAlign: TextAlign.center,
                      style: context.type.bodySmall,
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: _restore,
                          child: Text(context.tr('Retry connection')),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            if (await showServerSettings(
                                  context,
                                  widget.store,
                                ) &&
                                mounted) {
                              _restore();
                            }
                          },
                          icon: const Icon(Icons.dns_outlined, size: 18),
                          label: Text(context.tr('Change server')),
                        ),
                      ],
                    ),
                  ],
                  Reveal(
                    delay: 450,
                    child: Eyebrow(context.tr('Designed for your everyday')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Satellite extends StatelessWidget {
  const _Satellite({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: .15), blurRadius: 10),
      ],
    ),
  );
}
