import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/safe_to_spend.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';
import '../assistant/assistant_screen.dart';
import 'safe_to_spend_card.dart';
import 'spending_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onViewTransactions,
  });
  final FinanceStore store;
  final VoidCallback onViewTransactions;
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  bool _balanceVisible = true;
  // Charts start collapsed so the key numbers fit with less scrolling.
  bool _chartsOpen = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const FinanceSkeleton();
    final store = widget.store;
    final safe = SafeToSpend.forMonth(
      today: store.today,
      period: store.period,
      incomeCents: store.income,
      expenseCents: store.expenses,
      budgetCents: store.budget,
    );
    return PageContent(
      children: [
        Reveal(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Hello, {name} 👋', {
                  'name': store.fullName.split(' ').first,
                }),
                style: context.type.bodyMedium,
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('Your money at a glance'),
                style: context.type.headlineMedium,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  IconButton(
                    tooltip: context.tr('Previous dashboard month'),
                    onPressed: () => store.shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: SurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      onTap: _chooseMonth,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 16,
                            color: context.accent,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: AnimatedSwitcher(
                              duration: Motion.duration(context, Motion.quick),
                              child: Text(
                                context.monthLabel(store.period),
                                key: ValueKey(store.period),
                                style: context.type.titleMedium?.copyWith(
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: context.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Next dashboard month'),
                    onPressed: () => store.shiftMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (safe != null) ...[
          Reveal(
            delay: 40,
            child: SafeToSpendCard(data: safe, today: store.today),
          ),
          const SizedBox(height: 16),
        ],
        Reveal(
          delay: 60,
          child: AskCopilotCard(
            onTap: () => Navigator.pushNamed(context, '/assistant'),
          ),
        ),
        const SizedBox(height: 16),
        Reveal(
          delay: 80,
          child: HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Eyebrow(
                        context.tr('Total Balance'),
                        color: const Color(0xFFE4DDFF),
                      ),
                    ),
                    IconButton(
                      tooltip: _balanceVisible
                          ? context.tr('Hide balance')
                          : context.tr('Show balance'),
                      color: Colors.white.withValues(alpha: .85),
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          setState(() => _balanceVisible = !_balanceVisible),
                      icon: Icon(
                        _balanceVisible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .1),
                        ),
                      ),
                      child: Text(
                        context.currency.code,
                        style: const TextStyle(
                          fontSize: 12,
                          letterSpacing: 1,
                          color: Color(0xFFE4DDFF),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedSwitcher(
                    duration: Motion.duration(context, Motion.standard),
                    child: _balanceVisible
                        ? AnimatedMoney(
                            key: const ValueKey('visible-balance'),
                            cents: store.balance,
                            style: const TextStyle(
                              fontSize: 42,
                              letterSpacing: -1.8,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            '••••••',
                            key: const ValueKey('hidden-balance'),
                            semanticsLabel: context.tr('Balance hidden'),
                            style: const TextStyle(
                              fontSize: 42,
                              letterSpacing: 3,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                if (store.income > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.tr('{percent}% of this month’s income spent', {
                      'percent': (store.expenses / store.income * 100).round(),
                    }),
                    style: const TextStyle(
                      color: Color(0xFFEAE3FA),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Reveal(
          delay: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MetricCard(
                  label: context.tr('Total Income'),
                  amount: store.income,
                  icon: Icons.south_west_rounded,
                  color: context.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  label: context.tr('Total Expenses'),
                  amount: store.expenses,
                  icon: Icons.north_east_rounded,
                  color: context.isDark
                      ? AppColors.coral
                      : context.colors.error,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Reveal(
          delay: 220,
          child: SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Eyebrow(context.tr('Remaining Budget'))),
                    Text(
                      store.budget == 0
                          ? context.tr('No budget set')
                          : context.tr('{percent}% used', {
                              'percent': (store.expenses / store.budget * 100)
                                  .round(),
                            }),
                      style: TextStyle(color: context.accent, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: AnimatedMoney(
                          cents: store.remainingBudget,
                          style: context.type.headlineMedium,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      Icons.donut_large_rounded,
                      size: 26,
                      color: context.accent.withValues(alpha: .7),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AnimatedProgress(
                  value: store.budget == 0 ? 0 : store.expenses / store.budget,
                  color: store.remainingBudget < 0
                      ? context.colors.error
                      : context.accent,
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr('of {amount} planned this month', {
                    'amount': context.money(store.budget),
                  }),
                  style: context.type.bodySmall,
                ),
              ],
            ),
          ),
        ),
        SectionHeading(context.tr('Explore your money')),
        _ChartsSummary(
          store: store,
          open: _chartsOpen,
          onToggle: () => setState(() => _chartsOpen = !_chartsOpen),
        ),
        MotionSize(
          duration: Motion.duration(context, Motion.standard),
          alignment: Alignment.topCenter,
          child: _chartsOpen
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SpendingChart(store: store),
                )
              : const SizedBox(width: double.infinity),
        ),
        SectionHeading(
          context.tr('Recent transactions'),
          action: context.tr('View all'),
          onAction: widget.onViewTransactions,
        ),
        if (store.monthlyTransactions.isEmpty)
          SurfaceCard(
            child: Column(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  color: context.accent,
                  size: 36,
                ),
                const SizedBox(height: 12),
                Text(
                  context.tr('A fresh month, a clear view'),
                  style: context.type.titleMedium,
                ),
                const SizedBox(height: 5),
                Text(
                  context.tr('Add a transaction to start this month’s story.'),
                  style: context.type.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                // Empty state with a direct next step (no dead end).
                FilledButton.tonalIcon(
                  key: const ValueKey('empty-add-transaction'),
                  onPressed: store.expenseCategories.isEmpty
                      ? null
                      : () => Navigator.pushNamed(context, '/add-transaction'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.tr('Add your first transaction')),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ],
            ),
          ),
        for (final (index, transaction)
            in store.recentTransactions.take(3).indexed)
          Reveal(
            key: ValueKey(transaction.id),
            delay: index * 55,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                child: TransactionTile(transaction: transaction),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _chooseMonth() async {
    final store = widget.store;
    final date = await showDatePicker(
      context: context,
      helpText: context.tr('Choose a month to explore'),
      initialDate: store.period,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (date != null && mounted) store.setPeriod(date);
  }
}

/// Collapsed stand-in for the charts: one key insight plus a clear control to
/// open the full donut and cash-flow charts.
class _ChartsSummary extends StatelessWidget {
  const _ChartsSummary({
    required this.store,
    required this.open,
    required this.onToggle,
  });
  final FinanceStore store;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    String? top;
    var topCents = 0;
    for (final category in store.expenseCategories) {
      final cents = store.spentIn(category);
      if (cents > topCents) {
        top = category;
        topCents = cents;
      }
    }
    final insight = top == null || store.expenses == 0
        ? context.tr('No spending yet this month.')
        : context.tr(
            'Most spent on {category}: {amount} ({percent}% of spending)',
            {
              'category': context.tr(top),
              'amount': context.money(topCents),
              'percent': (topCents / store.expenses * 100).round(),
            },
          );
    return SurfaceCard(
      key: const ValueKey('charts-summary'),
      padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 10, 14),
      onTap: onToggle,
      child: Row(
        children: [
          if (top != null && topCents > 0) ...[
            CategoryBadge(category: top, size: 40),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(insight, style: context.type.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  open ? context.tr('Hide charts') : context.tr('Show charts'),
                  style: TextStyle(
                    color: context.accent,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            color: context.accent,
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });
  final String label;
  final int amount;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.all(17),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 17),
        ),
        const SizedBox(height: 15),
        Text(label, style: context.type.bodySmall),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedMoney(
            cents: amount,
            style: TextStyle(
              fontSize: 23,
              letterSpacing: -.8,
              fontWeight: FontWeight.w500,
              color: context.colors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr('This month'),
          style: context.type.bodySmall?.copyWith(fontSize: 12),
        ),
      ],
    ),
  );
}
