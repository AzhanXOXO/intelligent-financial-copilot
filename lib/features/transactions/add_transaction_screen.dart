import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../core/services/finance_repository.dart';
import '../../core/services/voice_input.dart';
import 'voice_entry.dart';
import '../../core/theme/app_theme.dart';
import '../../models/finance_transaction.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../shared/widgets/change_receipt.dart';
import '../../state/finance_store.dart';
import '../../l10n/l10n.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    required this.store,
    this.transaction,
    this.listen,
  });
  final FinanceStore store;
  final FinanceTransaction? transaction;

  /// Speech input; tests pass a fake. Defaults to the phone's recogniser.
  final VoiceListener? listen;
  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  TransactionType _type = TransactionType.expense;
  String? _category;
  late DateTime _date;
  bool _submitted = false;
  bool _saving = false;
  bool get _editing => widget.transaction != null;
  @override
  void initState() {
    super.initState();
    final item = widget.transaction;
    _date = item?.date ?? DateTime.now();
    if (item != null) {
      _type = item.type;
      _category = item.category;
      _amount.text = (item.amountCents / 100).toStringAsFixed(2);
      _description.text = item.description;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  int? _parseCents(String text) {
    if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(text.trim())) return null;
    final parts = text.trim().split('.');
    return int.parse(parts[0]) * 100 +
        (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final transaction = FinanceTransaction(
      id:
          widget.transaction?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      type: _type,
      amountCents: _parseCents(_amount.text)!,
      category: _category!,
      description: _description.text.trim(),
      date: _date,
    );
    try {
      if (_editing) {
        await widget.store.updateTransaction(transaction);
      } else {
        await widget.store.addTransaction(transaction);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAppMessage(context, e.toString());
      }
      return;
    }
    if (!mounted || !widget.store.authenticated) return;
    setState(() => _saving = false);
    final another = await showCopilotDialog<bool>(
      context: context,
      builder: (_) => ChangeReceipt(
        amountCents: transaction.amountCents,
        category: transaction.category,
        edited: _editing,
      ),
    );
    if (!mounted) return;
    if (another == true && !_editing) {
      _form.currentState!.reset();
      _amount.clear();
      _description.clear();
      setState(() {
        _submitted = false;
        _saving = false;
      });
    } else {
      Navigator.pop(context, transaction);
    }
  }

  /// Fills the form with what was spoken. The user still reviews and saves.
  void _applyDraft(TransactionDraft draft) {
    final categories = draft.type == TransactionType.expense
        ? widget.store.expenseCategories
        : widget.store.incomeCategories;
    setState(() {
      _type = draft.type;
      _category = categories.contains(draft.category) ? draft.category : null;
      if (draft.amountCents != null) {
        _amount.text = (draft.amountCents! / 100).toStringAsFixed(2);
      }
      if (draft.description.isNotEmpty) _description.text = draft.description;
      final today = DateTime.now();
      _date = draft.date.isAfter(today) ? today : draft.date;
      _submitted = true;
    });
    // Point out anything the sentence did not include.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _form.currentState?.validate();
    });
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) setState(() => _date = selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        _editing
            ? context.tr('Edit transaction')
            : context.tr('Add transaction'),
      ),
    ),
    body: SafeArea(
      child: PageContent(
        children: [
          Eyebrow(
            _editing
                ? context.tr('Fine-tune the details')
                : context.tr('A little update, a clearer picture'),
          ),
          const SizedBox(height: 20),
          if (!_editing) ...[
            VoiceEntryCard(
              store: widget.store,
              onDraft: _applyDraft,
              listen: widget.listen ?? listenOnce,
            ),
            const SizedBox(height: 18),
          ],
          Reveal(
            child: MotionSize(
              duration: Motion.duration(context, Motion.standard),
              alignment: Alignment.topCenter,
              curve: Curves.easeOutCubic,
              child: Form(
                key: _form,
                autovalidateMode: _submitted
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TypeSelector(
                      type: _type,
                      onChanged: (type) {
                        if (type == _type) return;
                        setState(() {
                          _type = type;
                          _category = null;
                        });
                      },
                    ),
                    const SizedBox(height: 22),
                    SurfaceCard(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  context.tr('How much?'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                context.currency.code,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const ValueKey('amount-field'),
                            controller: _amount,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                              LengthLimitingTextInputFormatter(11),
                            ],
                            // Amounts are typed left to right in every language.
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -1.5,
                              color: context.colors.onSurface,
                            ),
                            decoration: InputDecoration(
                              labelText: context.tr('Amount'),
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              prefixText: context.currency.prefix,
                              hintText: '0.00',
                              filled: false,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                            ),
                            validator: (v) {
                              final cents = _parseCents(v ?? '');
                              return cents == null || cents <= 0
                                  ? context.tr(
                                      'Enter a positive amount with up to 2 decimals',
                                    )
                                  : null;
                            },
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final amount in [10, 25, 50, 100])
                                ActionChip(
                                  label: Text(context.money(amount * 100)),
                                  onPressed: () {
                                    _amount.text = amount.toStringAsFixed(2);
                                    _amount.selection = TextSelection.collapsed(
                                      offset: _amount.text.length,
                                    );
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    DropdownButtonFormField<String>(
                      key: ValueKey('$_type-$_category'),
                      initialValue: _category,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(22),
                      menuMaxHeight: 360,
                      decoration: InputDecoration(
                        labelText: context.tr('Category'),
                        prefixIcon: Icon(
                          _category == null
                              ? Icons.category_outlined
                              : categoryIcon(_category!),
                        ),
                      ),
                      items:
                          (_type == TransactionType.expense
                                  ? widget.store.expenseCategories
                                  : widget.store.incomeCategories)
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category,
                                  child: Row(
                                    children: [
                                      Icon(
                                        categoryIcon(category),
                                        size: 17,
                                        color: categoryColor(category),
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(context.tr(category)),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (value) => setState(() => _category = value),
                      validator: (v) =>
                          v == null ? context.tr('Choose a category') : null,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 76,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount:
                            (_type == TransactionType.expense
                                    ? widget.store.expenseCategories
                                    : widget.store.incomeCategories)
                                .length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final category = (_type == TransactionType.expense
                              ? widget.store.expenseCategories
                              : widget.store.incomeCategories)[index];
                          final selected = _category == category;
                          return Semantics(
                            button: true,
                            selected: selected,
                            label: context.tr('Choose {category}', {
                              'category': context.tr(category),
                            }),
                            child: GestureDetector(
                              onTap: () => setState(() => _category = category),
                              child: AnimatedContainer(
                                duration: Motion.duration(
                                  context,
                                  Motion.standard,
                                ),
                                width: 84,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? categoryColor(category)
                                            .withValues(alpha: .16)
                                      : context.colors.surface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? categoryColor(category)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      categoryIcon(category),
                                      color: categoryColor(category),
                                      size: 23,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      context.tr(category.split(' &').first),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.type.bodySmall?.copyWith(
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      key: const ValueKey('description-field'),
                      controller: _description,
                      maxLength: 100,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: context.tr('Description'),
                        hintText: context.tr(
                          'Coffee, a payday, something nice…',
                        ),
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => (v?.trim().isEmpty ?? true)
                          ? context.tr('Add a short description')
                          : null,
                    ),
                    const SizedBox(height: 4),
                    SurfaceCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: Icon(
                          Icons.calendar_today_outlined,
                          color: context.accent,
                          size: 20,
                        ),
                        title: Text(context.tr('Date')),
                        subtitle: Text(
                          context.shortDate(_date),
                          style: context.type.bodySmall,
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: _selectDate,
                      ),
                    ),
                    const SizedBox(height: 26),
                    if (_saving) const LinearProgressIndicator(),
                    PremiumButton(
                      onPressed: _save,
                      label: _saving
                          ? context.tr('Saving…')
                          : (_editing
                                ? context.tr('Save changes')
                                : context.tr('Save transaction')),
                      icon: Icons.check_rounded,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.tr('Saved to your personal account.'),
                      textAlign: TextAlign.center,
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.type, required this.onChanged});
  final TransactionType type;
  final ValueChanged<TransactionType> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: type == TransactionType.expense
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.centerEnd,
              duration: Motion.duration(
                context,
                const Duration(milliseconds: 450),
              ),
              curve: Curves.easeOutBack,
              child: Container(
                width: constraints.maxWidth / 2,
                decoration: BoxDecoration(
                  color: context.accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final option in [
                TransactionType.expense,
                TransactionType.income,
              ])
                Expanded(
                  child: Semantics(
                    selected: type == option,
                    inMutuallyExclusiveGroup: true,
                    child: TextButton(
                      onPressed: () => onChanged(option),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        foregroundColor: type == option
                            ? context.accent
                            : context.muted,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            option == TransactionType.expense
                                ? Icons.north_east_rounded
                                : Icons.south_west_rounded,
                            size: 16,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              option == TransactionType.expense
                                  ? context.tr('Expense')
                                  : context.tr('Income'),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
