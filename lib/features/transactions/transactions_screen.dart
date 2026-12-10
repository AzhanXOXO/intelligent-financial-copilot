import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../models/finance_transaction.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, required this.store});
  final FinanceStore store;
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _filter = 'All';
  bool _monthOnly = false;
  final _search = TextEditingController();
  final _list = GlobalKey<SliverAnimatedListState>();
  late List<FinanceTransaction> _visible;
  // Set from the app's language; used to search translated category names.
  String _languageCode = 'en';
  @override
  void initState() {
    super.initState();
    _visible = _matching();
    widget.store.addListener(_sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _languageCode = context.language.code;
  }

  @override
  void dispose() {
    widget.store.removeListener(_sync);
    _search.dispose();
    super.dispose();
  }

  List<FinanceTransaction> _matching() =>
      (_monthOnly
              ? widget.store.monthlyTransactions
              : widget.store.transactions)
          .where(
            (t) =>
                (_filter == 'All' ||
                    t.type ==
                        (_filter == 'Income'
                            ? TransactionType.income
                            : TransactionType.expense)) &&
                // Search finds the English or the translated category name.
                '${t.description} ${t.category} ${translate(t.category, _languageCode)}'
                    .toLowerCase()
                    .contains(_search.text.toLowerCase()),
          )
          .toList();
  void _sync() {
    if (!mounted) return;
    final desired = _matching();
    final duration = Motion.duration(
      context,
      const Duration(milliseconds: 420),
    );
    for (var i = _visible.length - 1; i >= 0; i--) {
      if (!desired.any((item) => item.id == _visible[i].id)) {
        final removed = _visible.removeAt(i);
        _list.currentState?.removeItem(
          i,
          (context, animation) =>
              _animatedCard(removed, animation, removing: true),
          duration: duration,
        );
      }
    }
    for (var i = 0; i < desired.length; i++) {
      if (i < _visible.length && _visible[i].id == desired[i].id) {
        _visible[i] = desired[i];
        continue;
      }
      final existing = _visible.indexWhere((item) => item.id == desired[i].id);
      if (existing >= 0) {
        final moved = _visible.removeAt(existing);
        _list.currentState?.removeItem(
          existing,
          (context, animation) =>
              _animatedCard(moved, animation, removing: true),
          duration: duration,
        );
      }
      _visible.insert(i, desired[i]);
      _list.currentState?.insertItem(i, duration: duration);
    }
    setState(() {});
  }

  Future<void> _delete(FinanceTransaction transaction) async {
    if (widget.store.saving) return;
    final confirmed = await showCopilotDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Delete transaction?')),
        content: Text(
          context.tr('Remove {name} from your account?', {
            'name': transaction.description,
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Keep')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.store.removeTransaction(transaction.id);
    } catch (e) {
      if (mounted) showAppMessage(context, e.toString());
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.tr('Transaction removed')),
        action: SnackBarAction(
          label: context.tr('Undo'),
          onPressed: () async {
            try {
              await widget.store.addTransaction(transaction);
            } catch (e) {
              if (mounted) showAppMessage(context, e.toString());
            }
          },
        ),
      ),
    );
  }

  void _details(FinanceTransaction transaction) {
    final navigator = Navigator.of(context);
    showCopilotDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Center(
          child: CategoryBadge(category: transaction.category, size: 54),
        ),
        title: Text(transaction.description),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.ltr(
                '${transaction.isIncome ? '+' : '−'}${money(transaction.amountCents, currency: context.currency)}',
              ),
              style: context.type.headlineMedium?.copyWith(
                color: transaction.isIncome ? context.accent : null,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${context.tr(transaction.category)}\n${context.shortDate(transaction.date)}',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _delete(transaction);
            },
            child: Text(
              context.tr('Delete'),
              style: TextStyle(color: context.colors.error),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              navigator.pushNamed('/add-transaction', arguments: transaction);
            },
            child: Text(context.tr('Edit')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('Done')),
          ),
        ],
      ),
    );
  }

  Widget _animatedCard(
    FinanceTransaction item,
    Animation<double> animation, {
    bool removing = false,
  }) => SizeTransition(
    sizeFactor: animation.drive(CurveTween(curve: Curves.easeInOutCubic)),
    child: FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: animation.drive(
          Tween(
            begin: removing ? const Offset(.25, 0) : const Offset(0, .2),
            end: Offset.zero,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            onTap: removing ? null : () => _details(item),
            child: TransactionTile(transaction: item),
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 804),
      child: CustomScrollView(
        key: const PageStorageKey('transactions-scroll'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Eyebrow(context.tr('A story in every transaction')),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('Transactions'),
                    style: context.type.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'Tap a transaction to see or edit it. Swipe it to delete.',
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _search,
                    onChanged: (_) => _sync(),
                    decoration: InputDecoration(
                      hintText: context.tr('Search transactions'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 21),
                      suffixIcon: _search.text.isNotEmpty
                          ? IconButton(
                              tooltip: context.tr('Clear search'),
                              onPressed: () {
                                _search.clear();
                                _sync();
                              },
                              icon: const Icon(Icons.close, size: 18),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final filter in [
                        tx('All'),
                        tx('Income'),
                        tx('Expense'),
                      ])
                        ChoiceChip(
                          label: Text(context.tr(filter)),
                          showCheckmark: false,
                          selected: _filter == filter,
                          onSelected: (_) {
                            _filter = filter;
                            _sync();
                          },
                        ),
                      FilterChip(
                        label: Text(context.tr('This month')),
                        selected: _monthOnly,
                        onSelected: (value) {
                          _monthOnly = value;
                          _sync();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('{n} transactions · {period}', {
                            'n': _visible.length,
                            'period': _monthOnly
                                ? context.monthLabel(widget.store.period)
                                : context.tr('All dates'),
                          }),
                          style: context.type.bodySmall,
                        ),
                      ),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.swipe_right_alt_rounded
                            : Icons.swipe_left_alt_rounded,
                        size: 19,
                        color: context.muted,
                        semanticLabel: context.tr(
                          'Swipe a transaction to delete it',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          if (_visible.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.all(22),
              sliver: SliverToBoxAdapter(
                child: Reveal(
                  child: SurfaceCard(
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        SizedBox(
                          width: 140,
                          height: 112,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: context.accent.withValues(alpha: .08),
                                ),
                              ),
                              Transform.rotate(
                                angle: -.14,
                                child: Container(
                                  width: 66,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: context.colors.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: Design.shadow(context.isDark),
                                  ),
                                  child: Icon(
                                    Icons.receipt_long_outlined,
                                    size: 34,
                                    color: context.accent,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 10,
                                bottom: 0,
                                child: CircleAvatar(
                                  radius: 19,
                                  backgroundColor: context.accent,
                                  child: Icon(
                                    Icons.search,
                                    color: context.colors.onPrimary,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          context.tr('No matching transactions'),
                          style: context.type.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.tr(
                            'Try a different search or add a transaction.',
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            sliver: SliverAnimatedList(
              key: _list,
              initialItemCount: _visible.length,
              itemBuilder: (context, index, animation) {
                final item = _visible[index];
                return Dismissible(
                  key: ValueKey('dismiss-${item.id}'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) async {
                    await _delete(item);
                    return false;
                  },
                  background: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: context.colors.error.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: context.colors.error,
                      semanticLabel: context.tr('Delete'),
                    ),
                  ),
                  child: Reveal(
                    delay: index < 6 ? index * 45 : 0,
                    child: _animatedCard(item, animation),
                  ),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: 110 + MediaQuery.paddingOf(context).bottom),
          ),
        ],
      ),
    ),
  );
}
