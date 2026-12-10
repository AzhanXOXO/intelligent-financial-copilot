import 'package:flutter/widgets.dart';

import '../models/account_currency.dart';
import 'currency_scope.dart';

/// Exact integer formatting. Currency changes never rescale ledger amounts.
String money(
  int cents, {
  AccountCurrency currency = AccountCurrency.pkr,
  bool compact = false,
}) {
  if (compact) {
    final amount = cents.abs() / 100;
    final divisor = amount >= 1e9
        ? 1e9
        : amount >= 1e6
        ? 1e6
        : amount >= 1000
        ? 1000
        : 1;
    final suffix = divisor == 1e9
        ? 'b'
        : divisor == 1e6
        ? 'm'
        : divisor == 1000
        ? 'k'
        : '';
    final value = (amount / divisor).toStringAsFixed(divisor == 1 ? 0 : 1);
    return '${cents < 0 ? '-' : ''}${currency.prefix}$value$suffix';
  }
  final whole = (cents.abs() ~/ 100).toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  final fraction = cents.abs() % 100;
  // Retain existing fractional values even for JPY: never silently round money.
  final decimals = currency.displayDecimals == 0 && fraction != 0
      ? 2
      : currency.displayDecimals;
  final suffix = decimals == 0
      ? ''
      : '.${fraction.toString().padLeft(2, '0').padRight(decimals, '0')}';
  return '${cents < 0 ? '-' : ''}${currency.prefix}$whole$suffix';
}

extension CurrencyFormatting on BuildContext {
  AccountCurrency get currency => CurrencyScope.of(this);
  String money(int cents, {bool compact = false}) =>
      ltr(_contextMoney(cents, currency, compact));

  /// Keeps an amount like "-Rs. 1,500.00" in one left-to-right piece inside
  /// Arabic or Urdu text, so the minus sign and symbol stay in place. Uses
  /// left-to-right marks (not isolates, which Flutter measures wrongly) and a
  /// non-breaking space, so "Rs." is never split from the number.
  String ltr(String text) => Directionality.maybeOf(this) == TextDirection.rtl
      ? '\u200E${text.replaceAll(' ', '\u00A0')}\u200E'
      : text;
}

String _contextMoney(int cents, AccountCurrency currency, bool compact) =>
    money(cents, currency: currency, compact: compact);
