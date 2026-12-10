import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

const testEmail = String.fromEnvironment('TEST_EMAIL');
const testPassword = String.fromEnvironment('TEST_PASSWORD');
const stage = String.fromEnvironment('TEST_STAGE', defaultValue: 'create');

Future<void> settle(WidgetTester tester) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 45),
  );
  expect(tester.takeException(), isNull);
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await settle(tester);
}

Future<void> login(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), testEmail);
  await tester.enterText(find.byType(TextFormField).at(1), testPassword);
  FocusManager.instance.primaryFocus?.unfocus();
  await tap(tester, find.text('Login'));
  expect(find.text('Your money at a glance'), findsOneWidget);
}

Future<void> add(
  WidgetTester tester,
  String category,
  String amount,
  String description, {
  bool income = false,
}) async {
  await tap(tester, find.byTooltip('Add transaction'));
  if (income) await tap(tester, find.text('Income'));
  await tester.enterText(find.byKey(const ValueKey('amount-field')), amount);
  await tap(tester, find.byType(DropdownButtonFormField<String>));
  await tap(tester, find.text(category).last);
  await tester.enterText(
    find.byKey(const ValueKey('description-field')),
    description,
  );
  FocusManager.instance.primaryFocus?.unfocus();
  await tap(tester, find.text('Save transaction'));
  expect(find.text('Transaction saved'), findsOneWidget);
  await tap(tester, find.text('Done'));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('S24 real PHP/MariaDB flows: $stage', (tester) async {
    expect(testEmail, isNotEmpty);
    expect(testPassword, isNotEmpty);
    if (stage == 'create') await SecureTokenVault().clear();
    final store = FinanceStore();
    await tester.pumpWidget(FinancialCopilotApp(store: store));
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    // Secure-storage and HTTP work can finish after the splash animations settle.
    final startupTarget = stage != 'restore'
        ? find.text('Welcome back.')
        : find.text('Your money at a glance');
    final startupDeadline = DateTime.now().add(const Duration(seconds: 30));
    while (startupTarget.evaluate().isEmpty &&
        DateTime.now().isBefore(startupDeadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await settle(tester);
    if (stage == 'prime') {
      await login(tester);
      expect(await SecureTokenVault().read(), isNotNull);
      expect(store.transactions.length, 3);
      expect(store.budget, 1200000);
      return;
    }
    if (stage == 'create') {
      await tap(tester, find.text('Sign up'));
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'S24 Validation',
      );
      await tester.enterText(find.byType(TextFormField).at(1), testEmail);
      await tester.enterText(find.byType(TextFormField).at(2), testPassword);
      await tester.enterText(find.byType(TextFormField).at(3), testPassword);
      FocusManager.instance.primaryFocus?.unfocus();
      await tap(tester, find.text('Sign up'));
      expect(store.authenticated, isTrue);
      expect(store.transactions, isEmpty);
      expect(store.balance, 0);
      await tap(tester, find.text('Profile').last);
      await tap(tester, find.text('Log out'));
      await tap(tester, find.widgetWithText(TextButton, 'Log out'));
      expect(store.authenticated, isFalse);
      await login(tester);
      await add(tester, 'Salary', '100000', 'S24 Salary', income: true);
      await add(tester, 'Food', '2500.25', 'S24 Food');
      await add(tester, 'Transport', '1500', 'S24 Transport');
      await add(tester, 'Shopping', '5000', 'S24 Shopping');
      expect(store.income, 10000000);
      expect(store.expenses, 900025);
      expect(store.balance, 9099975);
      expect(store.spentIn('Food'), 250025);
      await tap(tester, find.text('Transactions').last);
      await tap(tester, find.text('S24 Food'));
      await tap(tester, find.text('Edit'));
      await tester.enterText(
        find.byKey(const ValueKey('amount-field')),
        '3000.75',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tap(tester, find.text('Save changes'));
      await tap(tester, find.text('Done'));
      expect(store.spentIn('Food'), 300075);
      await tap(tester, find.text('S24 Shopping'));
      await tap(tester, find.text('Delete'));
      await tap(tester, find.text('Delete'));
      expect(store.transactions.length, 3);
      expect(store.expenses, 450075);
      await tap(tester, find.text('Budget').last);
      await tap(tester, find.byTooltip('Edit budget limits'));
      await tester.enterText(
        find.byKey(const ValueKey('budget-limit-amount')),
        '10000',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tap(tester, find.text('Save budget'));
      expect(store.budget, 1000000);
      await tap(tester, find.byTooltip('Edit budget limits'));
      await tester.enterText(
        find.byKey(const ValueKey('budget-limit-amount')),
        '12000',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tap(tester, find.text('Save budget'));
      expect(store.budget, 1200000);
      expect(store.remainingBudget, 749925);
      await tap(tester, find.text('Dashboard').last);
    } else {
      // This run is launched after force-stop, with a new Dart isolate and store.
      expect(find.text('Your money at a glance'), findsOneWidget);
      expect(store.email, testEmail);
      expect(store.transactions.length, 3);
      expect(store.income, 10000000);
      expect(store.expenses, 450075);
      expect(store.balance, 9549925);
      expect(store.budget, 1200000);
      expect(store.remainingBudget, 749925);
      final token = store.repository.api.token;
      await tap(tester, find.text('Profile').last);
      await tap(tester, find.text('Log out'));
      await tap(tester, find.widgetWithText(TextButton, 'Log out'));
      expect(await SecureTokenVault().read(), isNull);
      final api = ApiClient()..token = token;
      await expectLater(
        api.request('dashboard/index.php'),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
      );
      api.close();
      await login(tester);
    }
    expect(store.error, isNull);
    expect(tester.takeException(), isNull);
  });
}
