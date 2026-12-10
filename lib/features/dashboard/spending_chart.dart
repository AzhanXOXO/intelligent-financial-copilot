import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../models/finance_transaction.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';

/// Geometry is interpolated only by fl_chart; all values come from the store.
class SpendingChart extends StatefulWidget {
  const SpendingChart({super.key, required this.store});
  final FinanceStore store;
  @override
  State<SpendingChart> createState() => _SpendingChartState();
}

class _SpendingChartState extends State<SpendingChart> {
  final _pages = PageController();
  bool _income = false;
  int _page = 0;
  int? _week;
  String? _selected;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _select(String? category) {
    HapticFeedback.selectionClick();
    setState(() => _selected = _selected == category ? null : category);
  }

  void _showPage(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: Motion.standard,
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final transactions = store.monthlyTransactions
        .where((t) => t.isIncome == _income)
        .toList();
    final allCategories = _income
        ? store.incomeCategories
        : store.expenseCategories;
    final amounts = <String, int>{
      for (final category in allCategories)
        category: store.categoryAmount(category, income: _income),
    };
    final categories = allCategories.where((c) => amounts[c]! > 0).toList();
    final total = _income ? store.income : store.expenses;
    final selected = categories.contains(_selected) ? _selected : null;
    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Money in motion'),
                  style: context.type.titleLarge,
                ),
              ),
              Icon(Icons.auto_graph_rounded, color: context.accent, size: 23),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('Tap a category. Swipe to explore cash flow.'),
            style: context.type.bodySmall,
          ),
          const SizedBox(height: 18),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              textStyle: context.type.labelLarge?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(color: context.colors.outlineVariant),
            ),
            segments: [
              ButtonSegment(
                value: false,
                label: Text(context.tr('Expenses')),
                icon: const Icon(Icons.north_east_rounded, size: 16),
              ),
              ButtonSegment(
                value: true,
                label: Text(context.tr('Income')),
                icon: const Icon(Icons.south_west_rounded, size: 16),
              ),
            ],
            selected: {_income},
            onSelectionChanged: (selection) {
              HapticFeedback.selectionClick();
              setState(() {
                _income = selection.first;
                _selected = null;
                _week = null;
              });
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final (index, label) in [
                context.tr('Categories'),
                context.tr('Cash flow'),
              ].indexed)
                Expanded(
                  child: TextButton(
                    key: ValueKey('chart-view-$index'),
                    onPressed: () => _showPage(index),
                    style: TextButton.styleFrom(
                      foregroundColor: _page == index
                          ? context.accent
                          : context.muted,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label, style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 7),
                        AnimatedContainer(
                          duration: Motion.duration(context, Motion.quick),
                          height: 3,
                          width: _page == index ? 36 : 8,
                          decoration: BoxDecoration(
                            color: _page == index
                                ? context.accent
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 238,
            child: PageView(
              key: const ValueKey('chart-pages'),
              controller: _pages,
              onPageChanged: (page) {
                HapticFeedback.selectionClick();
                setState(() => _page = page);
              },
              children: [
                _donut(context, amounts, categories, total, selected),
                _cashFlow(context),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 2; i++)
                AnimatedContainer(
                  duration: Motion.duration(context, Motion.quick),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _page == i ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _page == i
                        ? context.accent
                        : context.colors.outlineVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          MotionSize(
            duration: Motion.duration(context, Motion.standard),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: Motion.duration(context, Motion.standard),
              child: _page == 0
                  ? Column(
                      key: ValueKey('categories-$_income'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _categoryGrid(
                          context,
                          allCategories,
                          amounts,
                          selected,
                        ),
                        const SizedBox(height: 18),
                        _categoryDetail(
                          context,
                          transactions,
                          amounts,
                          total,
                          selected,
                        ),
                      ],
                    )
                  : _cashFlowDetail(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _donut(
    BuildContext context,
    Map<String, int> amounts,
    List<String> categories,
    int total,
    String? selected,
  ) {
    final color = selected == null ? context.accent : categoryColor(selected);
    return RepaintBoundary(
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: Motion.duration(context, Motion.standard),
            width: selected == null ? 208 : 216,
            height: selected == null ? 208 : 216,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: selected == null ? .025 : .07),
            ),
          ),
          ExcludeSemantics(
            child: PieChart(
              key: const ValueKey('spending-donut'),
              duration: Motion.duration(
                context,
                const Duration(milliseconds: 480),
              ),
              // Clamp data interpolation; elastic feedback belongs to the icons.
              curve: Curves.easeOutCubic,
              PieChartData(
                centerSpaceRadius: 68,
                sectionsSpace: 4,
                startDegreeOffset: -90,
                pieTouchData: PieTouchData(
                  touchCallback: (event, response) {
                    if (event is! FlTapUpEvent) return;
                    final index =
                        response?.touchedSection?.touchedSectionIndex ?? -1;
                    if (index >= 0 && index < categories.length) {
                      _select(categories[index]);
                    }
                  },
                ),
                sections: [
                  for (final category in categories)
                    PieChartSectionData(
                      value: amounts[category]!.toDouble(),
                      // The ring always has a positive radius, including its first frame.
                      radius: category == selected ? 30 : 21,
                      color: categoryColor(category).withValues(
                        alpha: selected == null || selected == category
                            ? 1
                            : .32,
                      ),
                      showTitle: false,
                      borderSide: category == selected
                          ? BorderSide(color: context.colors.surface, width: 2)
                          : BorderSide.none,
                    ),
                  if (categories.isEmpty)
                    PieChartSectionData(
                      value: 1,
                      radius: 21,
                      color: context.colors.outlineVariant,
                      showTitle: false,
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 126,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: Motion.duration(context, Motion.quick),
                  child: Text(
                    selected != null
                        ? context.tr(selected)
                        : (_income
                              ? context.tr('Total earned')
                              : context.tr('Total spent')),
                    key: ValueKey('$selected-$_income'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: context.type.bodySmall?.copyWith(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedMoney(
                    key: const ValueKey('chart-center-amount'),
                    cents: selected == null ? total : amounts[selected]!,
                    style: context.type.titleLarge?.copyWith(fontSize: 23),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  selected == null
                      ? context.tr('{n} categories', {'n': categories.length})
                      : _income
                      ? context.tr('{percent}% of income', {
                          'percent': (amounts[selected]! / total * 100).round(),
                        })
                      : context.tr('{percent}% of spending', {
                          'percent': (amounts[selected]! / total * 100).round(),
                        }),
                  textAlign: TextAlign.center,
                  style: context.type.bodySmall?.copyWith(
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryGrid(
    BuildContext context,
    List<String> categories,
    Map<String, int> amounts,
    String? selected,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 310 ? 4 : 3;
      final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
      return Wrap(
        spacing: 8,
        runSpacing: 14,
        children: [
          for (final category in categories)
            SizedBox(
              width: width,
              child: Semantics(
                button: true,
                selected: category == selected,
                label:
                    '${context.tr(category)}, ${context.money(amounts[category]!)}, ${_income ? context.tr('income') : context.tr('expenses')}',
                child: ExcludeSemantics(
                  child: PressDepth(
                    child: InkWell(
                      key: ValueKey('chart-category-$category'),
                      onTap: amounts[category]! > 0
                          ? () => _select(category)
                          : null,
                      borderRadius: BorderRadius.circular(18),
                      child: Column(
                        children: [
                          AnimatedScale(
                            duration: Motion.duration(context, Motion.standard),
                            curve: Curves.easeOutBack,
                            scale: category == selected ? 1.1 : 1,
                            child: AnimatedContainer(
                              duration: Motion.duration(
                                context,
                                Motion.standard,
                              ),
                              // Shadow radii must remain nonnegative on deselection.
                              curve: Curves.easeOutCubic,
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: categoryColor(category).withValues(
                                  alpha: category == selected
                                      ? 1
                                      : (amounts[category] == 0 ? .07 : .14),
                                ),
                                boxShadow: category == selected
                                    ? [
                                        BoxShadow(
                                          color: categoryColor(category)
                                              .withValues(alpha: .3),
                                          blurRadius: 16,
                                          offset: const Offset(0, 5),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                categoryIcon(category),
                                size: 21,
                                color: category == selected
                                    ? Colors.white
                                    : categoryColor(category),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.tr(
                              category == 'Food & dining' ? 'Food' : category,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: context.type.bodySmall?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              context.money(amounts[category]!),
                              style: context.type.bodySmall?.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.colors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _categoryDetail(
    BuildContext context,
    List<FinanceTransaction> transactions,
    Map<String, int> amounts,
    int total,
    String? selected,
  ) {
    final entries = selected == null
        ? transactions
        : transactions.where((t) => t.category == selected).toList();
    final color = selected == null ? context.accent : categoryColor(selected);
    final limit = selected == null ? null : widget.store.budgets[selected];
    return AnimatedSwitcher(
      duration: Motion.duration(context, Motion.standard),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .06),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey('$selected-$_income'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: .12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  selected == null
                      ? Icons.touch_app_rounded
                      : categoryIcon(selected),
                  color: color,
                  size: 21,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    selected != null
                        ? context.tr(selected)
                        : context.tr('Explore your categories'),
                    style: context.type.titleMedium?.copyWith(fontSize: 12),
                  ),
                ),
                if (selected != null)
                  IconButton(
                    tooltip: context.tr('Clear category selection'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 17),
                    onPressed: () => setState(() => _selected = null),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              selected == null
                  ? total == 0
                        ? (_income
                              ? context.tr('No income recorded for this month.')
                              : context.tr(
                                  'No expenses recorded for this month.',
                                ))
                        : context.tr(
                            'Tap a ring segment or an icon to see what is behind the numbers.',
                          )
                  : entries.length == 1
                  ? context.tr('1 transaction · {amount} this month', {
                      'amount': context.money(amounts[selected]!),
                    })
                  : context.tr('{n} transactions · {amount} this month', {
                      'n': entries.length,
                      'amount': context.money(amounts[selected]!),
                    }),
              style: context.type.bodySmall,
            ),
            if (selected != null && !_income && limit != null && limit > 0) ...[
              const SizedBox(height: 12),
              AnimatedProgress(
                value: amounts[selected]! / limit,
                color: color,
                height: 5,
              ),
              const SizedBox(height: 7),
              Text(
                context.tr('{left} left of {limit} budget', {
                  'left': context.money(limit - amounts[selected]!),
                  'limit': context.money(limit),
                }),
                style: context.type.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
            if (selected != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () =>
                      _showCategoryTransactions(context, selected, entries),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 40),
                    foregroundColor: color,
                  ),
                  label: Text(
                    context.tr('See transactions'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<int> _weeklyAmounts(bool income) {
    final weeks = List<int>.filled(5, 0);
    for (final t in widget.store.monthlyTransactions) {
      if (t.isIncome == income) weeks[(t.date.day - 1) ~/ 7] += t.amountCents;
    }
    return weeks;
  }

  Widget _cashFlow(BuildContext context) {
    final incomes = _weeklyAmounts(true);
    final expenses = _weeklyAmounts(false);
    final maxAmount = [...incomes, ...expenses].reduce(math.max).toDouble();
    final maxY = math.max(100.0, maxAmount * 1.18);
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 3, 4),
        child: BarChart(
          duration: Motion.duration(context, const Duration(milliseconds: 450)),
          curve: Curves.easeOutCubic,
          BarChartData(
            maxY: maxY,
            minY: 0,
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: maxY / 3,
              getDrawingHorizontalLine: (_) => FlLine(
                color: context.colors.outlineVariant.withValues(alpha: .5),
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 53,
                  interval: maxY / 3,
                  getTitlesWidget: (value, meta) => Text(
                    context.money(value.round(), compact: true),
                    style: context.type.bodySmall?.copyWith(fontSize: 12),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (value, meta) => Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      context.tr('W{n}', {'n': value.toInt() + 1}),
                      style: context.type.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
            barTouchData: BarTouchData(
              handleBuiltInTouches: false,
              touchCallback: (event, response) {
                if (event is! FlTapUpEvent) return;
                final index = response?.spot?.touchedBarGroupIndex;
                if (index != null) {
                  HapticFeedback.selectionClick();
                  setState(() => _week = _week == index ? null : index);
                }
              },
            ),
            barGroups: [
              for (var i = 0; i < 5; i++)
                BarChartGroupData(
                  x: i,
                  barsSpace: 4,
                  barRods: [
                    BarChartRodData(
                      toY: incomes[i].toDouble(),
                      color: context.accent.withValues(
                        alpha: _week == null || _week == i ? 1 : .25,
                      ),
                      width: _week == i ? 12 : 9,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    BarChartRodData(
                      toY: expenses[i].toDouble(),
                      color: AppColors.coral.withValues(
                        alpha: _week == null || _week == i ? 1 : .25,
                      ),
                      width: _week == i ? 12 : 9,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cashFlowDetail(BuildContext context) {
    final earned = _week == null
        ? widget.store.income
        : _weeklyAmounts(true)[_week!];
    final spent = _week == null
        ? widget.store.expenses
        : _weeklyAmounts(false)[_week!];
    return Container(
      key: const ValueKey('cash-flow-detail'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.accent.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _week == null
                ? context.tr('Monthly cash flow')
                : context.tr('Week {n} cash flow', {'n': _week! + 1}),
            style: context.type.titleMedium,
          ),
          const SizedBox(height: 16),
          _flowRow(context, context.tr('Earned'), earned, context.accent),
          const SizedBox(height: 10),
          _flowRow(context, context.tr('Spent'), spent, AppColors.coral),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Net cash flow'),
                  style: context.type.bodySmall,
                ),
              ),
              AnimatedMoney(
                cents: earned - spent,
                style: context.type.titleMedium?.copyWith(
                  color: context.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.tr(
              'Tap a bar to inspect a week. Swipe back for categories.',
            ),
            style: context.type.bodySmall,
          ),
          if (_week != null)
            TextButton(
              onPressed: () => setState(() => _week = null),
              child: Text(
                context.tr('Show full month'),
                style: const TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _flowRow(
    BuildContext context,
    String label,
    int amount,
    Color color,
  ) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: context.type.bodySmall)),
      Text(
        context.money(amount),
        style: context.type.titleMedium?.copyWith(fontSize: 12),
      ),
    ],
  );

  void _showCategoryTransactions(
    BuildContext context,
    String category,
    List<FinanceTransaction> entries,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .7,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
          children: [
            Row(
              children: [
                CategoryBadge(category: category),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.tr(category),
                    style: context.type.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Close category details'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              context.monthLabel(widget.store.period),
              style: context.type.bodySmall,
            ),
            const SizedBox(height: 8),
            for (final (index, entry) in entries.indexed)
              Reveal(
                delay: math.min(index * 45, 250),
                child: TransactionTile(transaction: entry),
              ),
          ],
        ),
      ),
    );
  }
}
