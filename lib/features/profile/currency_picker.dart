import 'package:flutter/material.dart';

import '../../models/account_currency.dart';
import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/l10n.dart';

class CurrencyPicker extends StatefulWidget {
  const CurrencyPicker({super.key, required this.selected});
  final AccountCurrency selected;
  @override
  State<CurrencyPicker> createState() => _CurrencyPickerState();
}

class _CurrencyPickerState extends State<CurrencyPicker> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final currencies = AccountCurrency.supported
        .where(
          (currency) =>
              // Match the English and the translated names.
              '${currency.country} ${currency.name} ${context.tr(currency.country)} ${context.tr(currency.name)} ${currency.code} ${currency.symbol}'
                  .toLowerCase()
                  .contains(_query.toLowerCase().trim()),
        )
        .toList();
    return Dialog(
      child: SizedBox(
        width: 440,
        height: MediaQuery.sizeOf(context).height * .65,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('Account currency'),
                      style: context.type.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Close currencies'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('currency-search'),
                decoration: InputDecoration(
                  hintText: context.tr('Search country or currency'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: currencies.isEmpty
                    ? Center(child: Text(context.tr('No matching currencies')))
                    : ListView.builder(
                        itemCount: currencies.length,
                        itemBuilder: (context, index) {
                          final currency = currencies[index];
                          final selected =
                              currency.code == widget.selected.code;
                          return ListTile(
                            key: ValueKey('currency-option-${currency.code}'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            selected: selected,
                            title: Text(context.tr(currency.country)),
                            subtitle: Text(
                              '${context.tr(currency.name)}\n${context.ltr('${currency.code} · ${currency.symbol}')}',
                            ),
                            isThreeLine: true,
                            trailing: selected
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: context.accent,
                                    semanticLabel: context.tr('Selected'),
                                  )
                                : null,
                            onTap: () => Navigator.pop(context, currency),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
