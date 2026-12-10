import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key, required this.store});
  final FinanceStore store;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  int _section = 0;
  String? _expandedCategory;
  double _dragDistance = 0;

  void _selectSection(int value) {
    if (_section == value) return;
    HapticFeedback.selectionClick();
    setState(() => _section = value);
  }

  Future<void> _editLimit([String? category]) async {
    if (widget.store.saving || widget.store.budgets.isEmpty) return;
    final edit = await showCopilotDialog<(String, int)>(
      context: context,
      builder: (_) => _BudgetEditor(
        store: widget.store,
        initialCategory: category ?? widget.store.budgets.keys.first,
      ),
    );
    if (edit == null || !mounted) return;
    try {
      await widget.store.updateBudget(edit.$1, edit.$2);
    } catch (e) {
      if (mounted) showAppMessage(context, e.toString());
      return;
    }
    if (!mounted) return;
    HapticFeedback.lightImpact();
    showAppMessage(
      context,
      context.tr('{category} budget updated. A little room to breathe.', {
        'category': context.tr(edit.$1),
      }),
    );
  }

  Future<void> _selectMonth() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: widget.store.period,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      initialDatePickerMode: DatePickerMode.year,
      helpText: context.tr('Choose a month'),
    );
    if (selected != null && mounted) widget.store.setPeriod(selected);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final ratio = store.budget == 0 ? 0.0 : store.expenses / store.budget;
      final statusColor = _budgetColor(context, ratio);
      final categories = store.budgets.entries.toList();
      final days = DateTime(store.period.year, store.period.month + 1, 0).day;
      return PageContent(
        children: [
          Eyebrow(context.tr('A plan that feels good')),
          const SizedBox(height: 8),
          Text(
            context.tr('Make a little room.'),
            style: context.type.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('Small plans. More freedom.'),
            style: context.type.bodyMedium,
          ),
          const SizedBox(height: 16),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                IconButton(
                  tooltip: context.tr('Previous budget month'),
                  onPressed: () => store.shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _selectMonth,
                    icon: const Icon(Icons.calendar_month_rounded, size: 17),
                    label: AnimatedSwitcher(
                      duration: Motion.duration(context, Motion.quick),
                      child: Text(
                        context.monthLabel(store.period),
                        key: ValueKey(store.period),
                        textAlign: TextAlign.center,
                        style: context.type.titleMedium,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Next budget month'),
                  onPressed: () => store.shiftMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Reveal(
            child: HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Eyebrow(
                              context.tr('Your monthly plan'),
                              color: Colors.white70,
                            ),
                            const SizedBox(height: 14),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AnimatedMoney(
                                cents: store.budget,
                                style: const TextStyle(
                                  fontSize: 37,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      _BudgetRing(value: ratio),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AnimatedProgress(
                    value: ratio,
                    height: 8,
                    color: ratio > 1 ? AppColors.coral : Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        ratio > 1
                            ? Icons.warning_amber_rounded
                            : Icons.auto_awesome_rounded,
                        color: Colors.white70,
                        size: 17,
                        semanticLabel: ratio > 1
                            ? context.tr('Over budget')
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ratio > 1
                              ? context.tr(
                                  'Time for a small adjustment. You can edit your limits.',
                                )
                              : ratio >= .85
                              ? context.tr(
                                  'Getting close. A little care goes a long way.',
                                )
                              : context.tr('You have room to enjoy the month.'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Reveal(
            delay: 80,
            child: Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: context.tr('Spent so far'),
                    value: store.expenses,
                    icon: Icons.north_east_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    label: store.remainingBudget < 0
                        ? context.tr('Over budget')
                        : context.tr('Left to enjoy'),
                    value: store.remainingBudget.abs(),
                    icon: Icons.savings_rounded,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _BudgetTabs(selected: _section, onSelected: _selectSection),
          const SizedBox(height: 18),
          GestureDetector(
            onHorizontalDragStart: (_) => _dragDistance = 0,
            onHorizontalDragUpdate: (details) =>
                _dragDistance += details.delta.dx,
            onHorizontalDragEnd: (details) {
              // In Arabic and Urdu the tabs are mirrored, so is the swipe.
              final rtl = Directionality.of(context) == TextDirection.rtl;
              if (rtl) _dragDistance = -_dragDistance;
              final speed = (details.primaryVelocity ?? 0) * (rtl ? -1 : 1);
              if (_dragDistance < -45 || speed < -300) _selectSection(1);
              if (_dragDistance > 45 || speed > 300) _selectSection(0);
            },
            child: MotionSize(
              duration: Motion.standard,
              alignment: Alignment.topCenter,
              curve: Curves.easeInOutCubic,
              child: AnimatedSwitcher(
                duration: Motion.duration(context, Motion.standard),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(.04, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _section == 0
                    ? Column(
                        key: const ValueKey('budget-overview'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      ratio > 1
                                          ? Icons.tune_rounded
                                          : Icons.check_circle_rounded,
                                      color: statusColor,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _budgetStatus(context, ratio),
                                        style: context.type.titleMedium,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: context.tr('Edit budget limits'),
                                      onPressed: () => _editLimit(),
                                      icon: const Icon(
                                        Icons.tune_rounded,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  context.tr('Your daily guide'),
                                  style: context.type.bodySmall,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Flexible(
                                      child: AnimatedMoney(
                                        cents: store.budget ~/ days,
                                        style: context.type.headlineMedium,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 3),
                                      child: Text(
                                        context.tr('/ day'),
                                        style: context.type.bodySmall,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  context.tr(
                                    'An average across {n} days, with room for real life.',
                                    {'n': days},
                                  ),
                                  style: context.type.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          SectionHeading(
                            context.tr('Where it’s going'),
                            action: context.tr('All categories'),
                            onAction: () => _selectSection(1),
                          ),
                          for (final entry
                              in (categories.toList()..sort(
                                    (a, b) => store
                                        .spentIn(b.key)
                                        .compareTo(store.spentIn(a.key)),
                                  ))
                                  .take(3))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _BudgetCategory(
                                category: entry.key,
                                limit: entry.value,
                                spent: store.spentIn(entry.key),
                                expanded: false,
                                onTap: () {
                                  setState(() => _expandedCategory = entry.key);
                                  _selectSection(1);
                                },
                                onEdit: () => _editLimit(entry.key),
                              ),
                            ),
                        ],
                      )
                    : Column(
                        key: const ValueKey('budget-categories'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  context.tr('Category budgets'),
                                  style: context.type.titleLarge,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _editLimit(),
                                icon: const Icon(Icons.edit_rounded, size: 16),
                                label: Text(context.tr('Edit limits')),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (final (index, entry) in categories.indexed)
                            Reveal(
                              delay: index * 40,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _BudgetCategory(
                                  category: entry.key,
                                  limit: entry.value,
                                  spent: store.spentIn(entry.key),
                                  expanded: _expandedCategory == entry.key,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(
                                      () => _expandedCategory =
                                          _expandedCategory == entry.key
                                          ? null
                                          : entry.key,
                                    );
                                  },
                                  onEdit: () => _editLimit(entry.key),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('Your monthly plans are saved to your account.'),
            textAlign: TextAlign.center,
            style: context.type.bodySmall,
          ),
        ],
      );
    },
  );
}

Color _budgetColor(BuildContext context, double ratio) => ratio > 1
    ? context.colors.error
    : ratio >= .85
    ? (context.isDark ? AppColors.gold : const Color(0xFF8F6114))
    : context.accent;

String _budgetStatus(BuildContext context, double ratio) => ratio > 1
    ? context.tr('Over budget')
    : ratio >= .85
    ? context.tr('Near the limit')
    : context.tr('Looking good · On track');

class _BudgetRing extends StatelessWidget {
  const _BudgetRing({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 74,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0, 1)),
            duration: Motion.duration(
              context,
              const Duration(milliseconds: 850),
            ),
            curve: Curves.easeOutCubic,
            builder: (_, progress, _) => CircularProgressIndicator(
              value: progress,
              strokeWidth: 5,
              strokeCap: StrokeCap.round,
              color: value > 1 ? AppColors.coral : Colors.white,
              backgroundColor: Colors.white.withValues(alpha: .18),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: FittedBox(
            child: Text(
              context.ltr('${(value * 100).round()}%'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _BudgetTabs extends StatelessWidget {
  const _BudgetTabs({required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        for (final (index, label) in [
          context.tr('Overview'),
          context.tr('Categories'),
        ].indexed)
          Expanded(
            child: Semantics(
              selected: index == selected,
              button: true,
              child: AnimatedContainer(
                duration: Motion.duration(context, Motion.standard),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: index == selected
                      ? context.accent.withValues(alpha: .14)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: TextButton(
                  key: ValueKey('budget-tab-$index'),
                  onPressed: () => onSelected(index),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: index == selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: index == selected ? context.accent : context.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });
  final String label;
  final int value;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (color ?? context.accent).withValues(alpha: .1),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 19, color: color ?? context.accent),
        ),
        const SizedBox(height: 12),
        Text(label, style: context.type.bodySmall),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedMoney(
            cents: value,
            style: context.type.titleLarge?.copyWith(
              color: color,
              fontSize: 23,
            ),
          ),
        ),
      ],
    ),
  );
}

class _BudgetCategory extends StatelessWidget {
  const _BudgetCategory({
    required this.category,
    required this.limit,
    required this.spent,
    required this.expanded,
    required this.onTap,
    required this.onEdit,
  });
  final String category;
  final int limit;
  final int spent;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final ratio = limit == 0 ? 0.0 : spent / limit;
    final color = _budgetColor(context, ratio);
    return SurfaceCard(
      key: ValueKey('budget-category-$category'),
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryBadge(category: category, size: 43),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(category), style: context.type.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      context.tr('{spent} of {limit}', {
                        'spent': context.money(spent),
                        'limit': context.money(limit),
                      }),
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              AnimatedRotation(
                turns: expanded ? .5 : 0,
                duration: Motion.duration(context, Motion.quick),
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: context.muted,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          AnimatedProgress(
            value: ratio,
            color: categoryColor(category),
            height: 7,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                ratio > 1
                    ? Icons.error_outline_rounded
                    : ratio >= .85
                    ? Icons.timelapse_rounded
                    : Icons.check_circle_rounded,
                color: color,
                size: 14,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ratio > 1
                      ? context.tr('{amount} over budget', {
                          'amount': context.money(spent - limit),
                        })
                      : ratio >= .85
                      ? context.tr('{amount} left · Near limit', {
                          'amount': context.money(limit - spent),
                        })
                      : context.tr('{amount} left · On track', {
                          'amount': context.money(limit - spent),
                        }),
                  style: context.type.bodySmall?.copyWith(color: color),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                context.ltr('${(ratio * 100).round()}%'),
                style: context.type.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          MotionSize(
            duration: Motion.standard,
            alignment: Alignment.topCenter,
            curve: Curves.easeInOutCubic,
            child: expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 18),
                      Divider(
                        color: context.colors.outlineVariant.withValues(
                          alpha: .5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        ratio > 1
                            ? context.tr(
                                'Plans can change. Adjust this limit to fit your month.',
                              )
                            : context.tr(
                                'This limit is yours to shape. Change it whenever you need.',
                              ),
                        style: context.type.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: Text(context.tr('Adjust limit')),
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _BudgetEditor extends StatefulWidget {
  const _BudgetEditor({required this.store, required this.initialCategory});
  final FinanceStore store;
  final String initialCategory;

  @override
  State<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends State<_BudgetEditor> {
  final _form = GlobalKey<FormState>();
  late String _category = widget.initialCategory;
  late final _amount = TextEditingController(
    text: (widget.store.budgets[_category]! / 100).toStringAsFixed(2),
  );

  int? _parseCents(String text) {
    final trimmed = text.trim();
    if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(trimmed)) return null;
    final parts = trimmed.split('.');
    final whole = int.tryParse(parts.first);
    if (whole == null) return null;
    final cents =
        whole * 100 +
        (parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0')));
    return cents > 0 ? cents : null;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop((_category, _parseCents(_amount.text)!));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: CategoryBadge(category: _category, size: 58)),
            const SizedBox(height: 18),
            Text(
              context.tr('Give it a little room.'),
              textAlign: TextAlign.center,
              style: context.type.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('A flexible plan for your month.'),
              textAlign: TextAlign.center,
              style: context.type.bodyMedium,
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              key: const ValueKey('budget-limit-category'),
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.tr('Category')),
              items: [
                for (final category in widget.store.budgets.keys)
                  DropdownMenuItem(
                    value: category,
                    child: Text(context.tr(category)),
                  ),
              ],
              onChanged: (category) {
                if (category == null) return;
                setState(() => _category = category);
                _amount.text = (widget.store.budgets[category]! / 100)
                    .toStringAsFixed(2);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('budget-limit-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              // Amounts are typed left to right in every language.
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: context.tr('Monthly limit'),
                prefixText: context.currency.prefix,
                hintText: '0.00',
              ),
              validator: (text) => _parseCents(text ?? '') == null
                  ? context.tr('Enter a positive amount with up to 2 decimals')
                  : null,
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('{amount} spent this month', {
                'amount': context.money(widget.store.spentIn(_category)),
              }),
              textAlign: TextAlign.center,
              style: context.type.bodySmall,
            ),
            const SizedBox(height: 24),
            PremiumButton(
              onPressed: _save,
              label: context.tr('Save budget'),
              icon: Icons.check_rounded,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.tr('Keep current limit')),
            ),
          ],
        ),
      ),
    ),
  );
}
