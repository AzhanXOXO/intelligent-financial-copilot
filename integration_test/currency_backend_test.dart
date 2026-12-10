import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/core/formatters.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

import 'real_backend_test.dart' as flows;

const currencyStage = String.fromEnvironment(
  'CURRENCY_STAGE',
  defaultValue: 'change',
);

Future<void> selectCurrency(
  WidgetTester tester,
  FinanceStore store,
  String code,
) async {
  await flows.tap(tester, find.text('Profile').last);
  await flows.tap(tester, find.byKey(const ValueKey('currency-setting')));
  await tester.enterText(find.byKey(const ValueKey('currency-search')), code);
  FocusManager.instance.primaryFocus?.unfocus();
  await flows.settle(tester);
  await flows.tap(tester, find.byKey(ValueKey('currency-option-$code')));
  expect(
    find.textContaining('without automatic exchange-rate conversion'),
    findsOneWidget,
  );
  await flows.tap(tester, find.byKey(const ValueKey('confirm-currency')));
  final deadline = DateTime.now().add(const Duration(seconds: 20));
  while (store.saving && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  await flows.settle(tester);
  expect(store.currency.code, code);
  expect(store.error, isNull);
  expect(find.text('${store.currency.name} ($code)'), findsOneWidget);
}

Future<void> verifyFinancialScreens(
  WidgetTester tester,
  FinanceStore store,
) async {
  String amount(int cents) => money(cents, currency: store.currency);
  // The real validation account's amounts must remain unchanged in every currency.
  expect(store.income, 10000000);
  expect(store.expenses, 450075);
  expect(store.balance, 9549925);
  expect(store.budget, 1200000);
  expect(store.remainingBudget, 749925);
  expect(store.transactions.length, 3);
  await flows.tap(tester, find.text('Dashboard').last);
  expect(find.text(store.currency.code), findsOneWidget);
  expect(find.text(amount(store.balance)), findsWidgets);
  expect(find.text(amount(store.income)), findsWidgets);
  expect(find.text(amount(store.expenses)), findsWidgets);
  await tester.ensureVisible(find.byKey(const ValueKey('chart-center-amount')));
  await flows.settle(tester);
  expect(find.text(amount(store.expenses)), findsWidgets);
  await flows.tap(tester, find.byKey(const ValueKey('chart-category-Food')));
  expect(find.text(amount(300075)), findsWidgets);
  await flows.tap(tester, find.text('Transactions').last);
  expect(find.text('+${amount(10000000)}'), findsWidgets);
  expect(find.text('−${amount(300075)}'), findsWidgets);
  await flows.tap(tester, find.text('S24 Food'));
  await flows.tap(tester, find.text('Edit'));
  expect(find.text(store.currency.code), findsOneWidget);
  expect(
    tester
        .widget<TextFormField>(find.byKey(const ValueKey('amount-field')))
        .controller!
        .text,
    '3000.75',
  );
  final editAmount = tester.widget<TextField>(
    find.descendant(
      of: find.byKey(const ValueKey('amount-field')),
      matching: find.byType(TextField),
    ),
  );
  expect(editAmount.decoration!.prefixText, store.currency.prefix);
  await flows.tap(tester, find.byTooltip('Back').first);
  await flows.tap(tester, find.byTooltip('Add transaction'));
  expect(find.text(store.currency.code), findsOneWidget);
  await flows.tap(tester, find.byTooltip('Back').first);
  await flows.tap(tester, find.text('Budget').last);
  expect(find.text(amount(store.budget)), findsWidgets);
  expect(find.text(amount(store.remainingBudget)), findsWidgets);
  await flows.tap(tester, find.byTooltip('Edit budget limits'));
  final budgetAmount = tester.widget<TextField>(
    find.descendant(
      of: find.byKey(const ValueKey('budget-limit-amount')),
      matching: find.byType(TextField),
    ),
  );
  expect(budgetAmount.decoration!.prefixText, store.currency.prefix);
  expect(budgetAmount.controller!.text, '12000.00');
  await flows.tap(tester, find.text('Keep current limit'));
  expect(tester.takeException(), isNull);
}

Future<void> logoutLogin(
  WidgetTester tester,
  FinanceStore store,
  String code,
) async {
  await flows.tap(tester, find.text('Profile').last);
  await flows.tap(tester, find.text('Log out'));
  await flows.tap(tester, find.widgetWithText(TextButton, 'Log out'));
  expect(store.authenticated, isFalse);
  await flows.login(tester);
  expect(store.currency.code, code);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('S24 currency selection and persistence: $currencyStage', (
    tester,
  ) async {
    final store = FinanceStore();
    await tester.pumpWidget(FinancialCopilotApp(store: store));
    final deadline = DateTime.now().add(const Duration(seconds: 35));
    while (!store.authenticated &&
        find.text('Welcome back.').evaluate().isEmpty &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await flows.settle(tester);
    if (currencyStage == 'change' && !store.authenticated) {
      await flows.login(tester);
    }
    // Restore stages must reach the dashboard without entering credentials.
    expect(store.authenticated, isTrue);
    expect(store.email, flows.testEmail);
    if (currencyStage == 'change') {
      // Allow reruns after an interrupted test while preserving the account data.
      if (store.currency.code != 'PKR') {
        await selectCurrency(tester, store, 'PKR');
      }
      expect(store.currency.code, 'PKR');
      await verifyFinancialScreens(tester, store);
      await selectCurrency(tester, store, 'USD');
      await verifyFinancialScreens(tester, store);
      await logoutLogin(tester, store, 'USD');
    } else if (currencyStage == 'restore_usd') {
      expect(store.currency.code, 'USD');
      await verifyFinancialScreens(tester, store);
      for (final code in ['AED', 'GBP', 'PKR']) {
        await selectCurrency(tester, store, code);
        await verifyFinancialScreens(tester, store);
      }
      await logoutLogin(tester, store, 'PKR');
    } else {
      expect(store.currency.code, 'PKR');
      await verifyFinancialScreens(tester, store);
    }
    expect(store.error, isNull);
  });
}
