import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/l10n.dart';
import 'motion.dart';

/// Finite success animation shown after the API persists a transaction.
class ChangeReceipt extends StatelessWidget {
  const ChangeReceipt({
    super.key,
    required this.amountCents,
    required this.category,
    this.edited = false,
  });
  final int amountCents;
  final String category;
  final bool edited;
  @override
  Widget build(BuildContext context) => AlertDialog(
    contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
    title: Text(
      edited
          ? context.tr('Transaction updated')
          : context.tr('Transaction saved'),
      textAlign: TextAlign.center,
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.duration(context, const Duration(milliseconds: 850)),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => SizedBox(
            width: 150,
            height: 140,
            child: CustomPaint(
              painter: _SuccessPainter(progress, context.accent),
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedMoney(
            cents: amountCents,
            style: context.type.headlineLarge,
          ),
        ),
        const SizedBox(height: 8),
        Text(context.tr(category), style: context.type.titleMedium),
        const SizedBox(height: 10),
        Text(
          context.tr('Your overview and budget are up to date.'),
          textAlign: TextAlign.center,
        ),
      ],
    ),
    actionsAlignment: MainAxisAlignment.center,
    actions: [
      if (!edited)
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.tr('Add another')),
        ),
      FilledButton(
        onPressed: () => Navigator.pop(context, false),
        style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
        child: Text(context.tr('Done')),
      ),
    ],
  );
}

class _SuccessPainter extends CustomPainter {
  _SuccessPainter(this.progress, this.color);
  final double progress;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      33 + 12 * progress,
      Paint()..color = color.withValues(alpha: .08),
    );
    canvas.drawCircle(center, 26 + 6 * progress, Paint()..color = color);
    final path = Path()
      ..moveTo(center.dx - 14, center.dy)
      ..lineTo(center.dx - 3, center.dy + 10)
      ..lineTo(center.dx + 16, center.dy - 12);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < 10; i++) {
      final angle = i * math.pi / 5;
      final radius = 43 + 20 * progress;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * radius,
        2.5,
        Paint()..color = color.withValues(alpha: .6 * (1 - progress * .6)),
      );
    }
  }

  @override
  bool shouldRepaint(_SuccessPainter old) =>
      old.progress != progress || old.color != color;
}
