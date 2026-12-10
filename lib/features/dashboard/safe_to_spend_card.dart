import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/safe_to_spend.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../l10n/l10n.dart';

/// Answers the question students actually have: "How much can I spend today
/// and still make it to the end of the month?"
class SafeToSpendCard extends StatelessWidget {
  const SafeToSpendCard({super.key, required this.data, required this.today});
  final SafeToSpend data;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final warn = context.colors.error;
    final ok = context.isDark ? AppColors.mint : const Color(0xFF1A7F69);
    final (IconData icon, Color color, String status) = !data.hasPlan
        ? (
            Icons.lightbulb_outline_rounded,
            context.accent,
            context.tr(
              'Set a budget or add this month’s income to see your daily amount.',
            ),
          )
        : data.overspent
        ? (
            Icons.error_outline_rounded,
            warn,
            data.basis == SafeToSpendBasis.budget
                ? context.tr(
                    'Over your monthly budget by {amount}. Try to pause extra spending.',
                    {'amount': context.money(-data.remainingCents)},
                  )
                : context.tr(
                    'Over your income this month by {amount}. Try to pause extra spending.',
                    {'amount': context.money(-data.remainingCents)},
                  ),
          )
        : data.runsOutEarly
        ? (
            Icons.warning_amber_rounded,
            warn,
            context.tr('At this pace, money runs out around {day}.', {
              'day': _dayLabel(context, today, data.runOutDay!),
            }),
          )
        : (
            Icons.check_circle_outline_rounded,
            ok,
            context.tr('At this pace, your money lasts the month.'),
          );
    final daysText = data.daysLeft == 1
        ? context.tr('Last day of the month')
        : context.tr('{n} days left this month', {'n': data.daysLeft});
    final basis = data.basis == SafeToSpendBasis.budget
        ? context.tr('Based on your monthly budget.')
        : context.tr('Based on your income this month.');
    final title = context.tr('Safe to spend today');
    final summary = data.hasPlan
        ? '$title: ${context.money(data.dailyCents)}. $status $daysText. $basis'
        : '$title. $status';

    return Semantics(
      key: const ValueKey('safe-to-spend'),
      container: true,
      label: summary,
      child: ExcludeSemantics(
        child: SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(title),
              if (data.hasPlan) ...[
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedMoney(
                    key: const ValueKey('safe-to-spend-amount'),
                    cents: data.dailyCents,
                    style: context.type.headlineMedium?.copyWith(
                      color: data.overspent ? warn : null,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 8),
                  Expanded(child: Text(status, style: context.type.bodyMedium)),
                ],
              ),
              if (data.hasPlan) ...[
                const SizedBox(height: 8),
                Text('$daysText · $basis', style: context.type.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // "Dec 24": the run-out day always falls in the current month.
  static String _dayLabel(BuildContext context, DateTime today, int day) =>
      context.dayMonth(DateTime(today.year, today.month, day));
}
