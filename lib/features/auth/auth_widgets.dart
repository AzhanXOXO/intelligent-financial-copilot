import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../l10n/l10n.dart';
import '../../l10n/language_scope.dart';
import '../../state/finance_store.dart';

/// "Continue with Google": signs in, or creates the account on first use.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key, required this.store});
  final FinanceStore store;
  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool _busy = false;

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final signedIn = await widget.store.loginWithGoogle();
      if (!mounted) return;
      if (signedIn && widget.store.authenticated) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      } else if (!signedIn) {
        showAppMessage(context, 'Google sign-in was cancelled.');
      }
    } catch (e) {
      if (mounted) showAppMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(context.tr('or'), style: context.type.bodySmall),
          ),
          const Expanded(child: Divider()),
        ],
      ),
      const SizedBox(height: 12),
      PressDepth(
        child: OutlinedButton.icon(
          key: const ValueKey('google-sign-in'),
          onPressed: _busy ? null : _signIn,
          icon: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.account_circle_outlined, size: 20),
          label: Text(context.tr('Continue with Google')),
        ),
      ),
    ],
  );
}

/// Email check that answers in the user's language.
FormFieldValidator<String> emailValidator(BuildContext context) =>
    (value) =>
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
        ? null
        : context.tr('Enter a valid email address');

FormFieldValidator<String> passwordValidator(BuildContext context) =>
    (value) => (value?.length ?? 0) >= 8
    ? null
    : context.tr('Use at least 8 characters');

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    this.back = false,
    this.preview,
  });
  final String title;
  final String subtitle;
  final Widget form;
  final bool back;
  final Widget? preview;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: back ? AppBar() : null,
    body: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(.8, -1),
          radius: 1.2,
          colors: [context.accent.withValues(alpha: .09), Colors.transparent],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 740 && preview != null;
            final introduction = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Reveal(child: Text(title, style: context.type.headlineLarge)),
                const SizedBox(height: 10),
                Reveal(delay: 80, child: Text(subtitle)),
                if (preview != null) ...[
                  const SizedBox(height: 22),
                  Reveal(delay: 100, child: preview!),
                ],
              ],
            );
            final fields = Reveal(
              delay: 150,
              child: MotionSize(
                duration: Motion.duration(context, Motion.standard),
                alignment: Alignment.topCenter,
                curve: Curves.easeOutCubic,
                child: form,
              ),
            );
            return Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 22,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 920 : 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Reveal(
                        child: Row(
                          children: [
                            const BrandMark(size: 44),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'copilot',
                                    style: context.type.titleLarge?.copyWith(
                                      fontSize: 25,
                                      letterSpacing: context.spacing(-.8),
                                    ),
                                  ),
                                  Text(
                                    context.tr('Intelligent Financial Copilot'),
                                    style: context.type.bodySmall?.copyWith(
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Language can be changed before signing in.
                            const LanguageButton(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: introduction),
                            const SizedBox(width: 38),
                            Expanded(child: fields),
                          ],
                        ),
                      if (!wide) ...[
                        introduction,
                        const SizedBox(height: 22),
                        fields,
                      ],
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.layers_outlined,
                            size: 13,
                            color: context.muted,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              context.tr('Made for a calmer money routine'),
                              style: context.type.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label,
    this.validator,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
  });
  final TextEditingController controller;

  /// Field label; defaults to "Password" in the user's language.
  final String? label;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _hidden,
    autocorrect: false,
    enableSuggestions: false,
    onChanged: widget.onChanged,
    textInputAction: widget.textInputAction,
    validator: widget.validator ?? passwordValidator(context),
    decoration: InputDecoration(
      labelText: widget.label ?? context.tr('Password'),
      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
      suffixIcon: IconButton(
        tooltip: _hidden
            ? context.tr('Show password')
            : context.tr('Hide password'),
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: AnimatedSwitcher(
          duration: Motion.duration(context, Motion.quick),
          child: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            key: ValueKey(_hidden),
            size: 20,
          ),
        ),
      ),
    ),
  );
}

/// Swipeable, finite-motion previews built from local vector shapes.
final _featurePreviews = [
  _FeaturePreview(
    index: 0,
    title: tx('Your money.\nOne lovely view.'),
    subtitle: tx('See where it goes,\nand where you can grow.'),
    colors: [Color(0xFF9869EE), Color(0xFF6264E7)],
  ),
  _FeaturePreview(
    index: 1,
    title: tx('Small steps.\nBigger possibilities.'),
    subtitle: tx('Make room for goals\nthat mean something.'),
    colors: [Color(0xFF6785EA), Color(0xFF7365DB)],
  ),
  _FeaturePreview(
    index: 2,
    title: tx('A rhythm that\nworks for you.'),
    subtitle: tx('Explore your cash flow\nand plan with confidence.'),
    colors: [Color(0xFF8876CE), Color(0xFFAA70CF)],
  ),
];

class AuthFeatureCarousel extends StatefulWidget {
  const AuthFeatureCarousel({super.key});

  @override
  State<AuthFeatureCarousel> createState() => _AuthFeatureCarouselState();
}

class _AuthFeatureCarouselState extends State<AuthFeatureCarousel> {
  final _pages = PageController();
  int _current = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: Motion.standard,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = _featurePreviews.fold<double>(154, (largest, preview) {
        return math.max(
          largest,
          preview.layoutHeight(context, constraints.maxWidth),
        );
      });
      return Semantics(
        label: context.tr('Swipe to explore Copilot features'),
        child: Column(
          children: [
            SizedBox(
              height: height,
              child: PageView(
                controller: _pages,
                onPageChanged: (value) => setState(() => _current = value),
                children: _featurePreviews,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    context.tr('Swipe to explore'),
                    style: context.type.bodySmall,
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    for (var index = 0; index < 3; index++)
                      Semantics(
                        label: context.tr('Preview {n} of 3', {'n': index + 1}),
                        selected: index == _current,
                        button: true,
                        child: InkWell(
                          onTap: () => _go(index),
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            width: 28,
                            height: 36,
                            child: Center(
                              child: AnimatedContainer(
                                duration: Motion.duration(
                                  context,
                                  Motion.quick,
                                ),
                                width: index == _current ? 20 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: index == _current
                                      ? context.accent
                                      : context.accent.withValues(alpha: .18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: context.tr('Show next preview'),
                      onPressed: () => _go((_current + 1) % 3),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.arrow_forward_rounded,
                        size: 17,
                        color: context.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _FeaturePreview extends StatelessWidget {
  const _FeaturePreview({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.colors,
  });
  final int index;
  final String title;
  final String subtitle;
  final List<Color> colors;

  static const titleStyle = TextStyle(
    fontSize: 17,
    height: 1.23,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const subtitleStyle = TextStyle(
    fontSize: 12,
    height: 1.4,
    color: Color(0xCCFFFFFF),
  );

  double layoutHeight(BuildContext context, double width) {
    final stacked = width - 2 < 340;
    final textWidth = math.max(1.0, width - 42 - (stacked ? 0 : 102));
    double measure(String value, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: textWidth);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final copyHeight =
        measure(context.tr(title), _titleStyle(context)) +
        9 +
        measure(context.tr(subtitle), subtitleStyle);
    return 48 + (stacked ? copyHeight + 8 + 64 : math.max(100, copyHeight));
  }

  TextStyle _titleStyle(BuildContext context) =>
      titleStyle.copyWith(letterSpacing: context.spacing(-.3));

  Widget _copy(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.tr(title), style: _titleStyle(context)),
      const SizedBox(height: 9),
      Text(context.tr(subtitle), style: subtitleStyle),
    ],
  );

  Widget _illustration(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Motion.duration(context, const Duration(milliseconds: 900)),
    curve: Curves.easeOutCubic,
    builder: (context, value, _) => CustomPaint(
      size: const Size(92, 100),
      painter: _PreviewPainter(index: index, progress: value),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              right: -22,
              top: -58,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .08),
                    width: 22,
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) => Padding(
                padding: const EdgeInsets.all(20),
                child: constraints.maxWidth < 340
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _copy(context),
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: FittedBox(child: _illustration(context)),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: _copy(context)),
                          const SizedBox(width: 10),
                          _illustration(context),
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

class _PreviewPainter extends CustomPainter {
  const _PreviewPainter({required this.index, required this.progress});
  final int index;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()..color = Colors.white.withValues(alpha: .15);
    final center = Offset(size.width / 2, size.height / 2);
    if (index == 0) {
      final track = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .18);
      canvas.drawCircle(center, 32, track);
      const colors = [
        Color(0xFF9FE8D5),
        Color(0xFFFFD59A),
        Color(0xFFFFA5C9),
        Colors.white,
      ];
      var start = -math.pi / 2;
      for (var i = 0; i < colors.length; i++) {
        final angle = [2.1, 1.55, 1.3, .95][i] * progress;
        track.color = colors[i];
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: 32),
          start,
          angle,
          false,
          track,
        );
        start += angle + .095;
      }
      canvas.drawCircle(center, 5, Paint()..color = Colors.white);
      canvas.drawCircle(
        const Offset(84, 14),
        4,
        Paint()..color = const Color(0xFFFFD59A),
      );
    } else if (index == 1) {
      for (final radius in [36.0, 25.0, 13.0]) {
        canvas.drawCircle(
          center,
          radius,
          Paint()..color = Colors.white.withValues(alpha: .12),
        );
      }
      final path = Path()
        ..moveTo(25, 54)
        ..lineTo(40, 67)
        ..lineTo(70, 34);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFB6F3DF)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 6 * progress,
      );
      canvas.drawCircle(
        Offset(75, 21 - progress * 3),
        4,
        Paint()..color = const Color(0xFFFFD59A),
      );
      canvas.drawCircle(
        const Offset(15, 76),
        3,
        Paint()..color = Colors.white.withValues(alpha: .7),
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 8, 92, 84),
          const Radius.circular(18),
        ),
        white,
      );
      const heights = [28.0, 40.0, 32.0, 53.0, 45.0];
      for (var i = 0; i < heights.length; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              13 + i * 14,
              79 - heights[i] * progress,
              8,
              heights[i] * progress,
            ),
            const Radius.circular(4),
          ),
          Paint()
            ..color = i == 3
                ? const Color(0xFFFFD59A)
                : Colors.white.withValues(alpha: .8),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.index != index;
}
