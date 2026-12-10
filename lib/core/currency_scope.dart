import 'package:flutter/widgets.dart';

import '../models/account_currency.dart';

/// Presentation-only projection of FinanceStore.currency; holds no separate state.
/// Above the Navigator so dialogs and all routes share the same preference.
class CurrencyScope extends InheritedWidget {
  const CurrencyScope({
    super.key,
    required this.currency,
    required super.child,
  });
  final AccountCurrency currency;
  static AccountCurrency of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CurrencyScope>()?.currency ??
      AccountCurrency.pkr;
  @override
  bool updateShouldNotify(CurrencyScope oldWidget) =>
      currency.code != oldWidget.currency.code;
}
