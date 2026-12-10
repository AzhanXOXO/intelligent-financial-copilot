import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';

abstract final class Motion {
  static const quick = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 360);
  static const entrance = Duration(milliseconds: 600);
  static Duration duration(BuildContext context, Duration value) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : value;
}

/// One-shot, staggerable entrance. Child is cached during animation frames.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = 0});
  final Widget child;
  final int delay;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.entrance,
  );
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  Timer? _timer;
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _timer?.cancel();
      _controller.value = 1;
    } else if (!_started) {
      _timer = Timer(Duration(milliseconds: widget.delay), () {
        if (mounted) _controller.forward();
      });
    }
    _started = true;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, .045),
        end: Offset.zero,
      ).animate(_curve),
      child: widget.child,
    ),
  );
}

/// Pointer feedback without competing with a child's tap/scroll recognizers.
class PressDepth extends StatefulWidget {
  const PressDepth({super.key, required this.child});
  final Widget child;
  @override
  State<PressDepth> createState() => _PressDepthState();
}

class _PressDepthState extends State<PressDepth> {
  bool _pressed = false;
  bool _hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hover = true),
    onExit: (_) => setState(() => _hover = false),
    child: Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? .985 : 1,
        duration: Motion.duration(context, Motion.quick),
        curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: _hover && !_pressed ? const Offset(0, -.01) : Offset.zero,
          duration: Motion.duration(context, Motion.quick),
          child: widget.child,
        ),
      ),
    ),
  );
}

class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney({super.key, required this.cents, this.style});
  final int cents;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.money(cents),
    excludeSemantics: true,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: cents.toDouble()),
      duration: Motion.duration(context, const Duration(milliseconds: 900)),
      curve: Curves.easeOutCubic,
      // Amounts always read left to right, also in Arabic and Urdu.
      builder: (context, value, _) => Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          context.money(value.round()),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.fade,
          style: (style ?? Theme.of(context).textTheme.headlineMedium)
              ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    ),
  );
}

class AnimatedProgress extends StatelessWidget {
  const AnimatedProgress({
    super.key,
    required this.value,
    required this.color,
    this.height = 7,
  });
  final double value;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0, 1)),
    duration: Motion.duration(context, const Duration(milliseconds: 850)),
    curve: Curves.easeOutCubic,
    builder: (_, progress, _) => LinearProgressIndicator(
      value: progress,
      minHeight: height,
      borderRadius: BorderRadius.circular(20),
      color: color,
      backgroundColor: color.withValues(alpha: .12),
    ),
  );
}

class CopilotPageTransitions extends PageTransitionsBuilder {
  const CopilotPageTransitions();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(
          Tween(begin: const Offset(.035, .02), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}

Future<T?> showCopilotDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black.withValues(alpha: .65),
  transitionDuration: Motion.duration(context, Motion.standard),
  pageBuilder: (context, _, _) => builder(context),
  transitionBuilder: (context, animation, _, child) {
    final curve = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: curve,
      child: ScaleTransition(
        scale: curve.drive(Tween(begin: .95, end: 1.0)),
        child: child,
      ),
    );
  },
);

/// Bypass layout animation entirely when motion is disabled. A zero-duration
/// AnimatedSize can invalidate itself during layout on some Flutter versions.
class MotionSize extends StatelessWidget {
  const MotionSize({
    super.key,
    required this.child,
    required this.duration,
    this.alignment = Alignment.center,
    this.curve = Curves.linear,
  });
  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;
  final Curve curve;
  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: duration,
          alignment: alignment,
          curve: curve,
          child: child,
        );
}
