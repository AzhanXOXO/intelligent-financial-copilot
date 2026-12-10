import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/core/safe_to_spend.dart';

void main() {
  // 31-day month: 21 days left including today.
  final today = DateTime(2026, 12, 11);
  final period = DateTime(2026, 12);

  SafeToSpend? calc({int income = 0, int spent = 0, int budget = 0}) =>
      SafeToSpend.forMonth(
        today: today,
        period: period,
        incomeCents: income,
        expenseCents: spent,
        budgetCents: budget,
      );

  test('uses the budget when set and divides what is left by days left', () {
    final r = calc(income: 5000000, budget: 3100000, spent: 1000000)!;
    expect(r.basis, SafeToSpendBasis.budget);
    expect(r.daysLeft, 21);
    expect(r.remainingCents, 2100000);
    expect(r.dailyCents, 100000);
    expect(r.overspent, isFalse);
  });

  test('falls back to income, and to no plan when neither exists', () {
    expect(calc(income: 2100000)!.basis, SafeToSpendBasis.income);
    final none = calc(spent: 5000)!;
    expect(none.hasPlan, isFalse);
    expect(none.dailyCents, 0);
  });

  test('projects the run-out day from the current pace', () {
    // 2,000 of a 3,100 budget spent in 11 days: 3100 * 11 / 2000 = 17.05,
    // so the money runs out on day 18.
    final early = calc(budget: 310000, spent: 200000)!;
    expect(early.runsOutEarly, isTrue);
    expect(early.runOutDay, 18);
    // Slow pace lasts the month.
    final fine = calc(budget: 310000, spent: 50000)!;
    expect(fine.runsOutEarly, isFalse);
    expect(fine.runOutDay, isNull);
  });

  test('overspending reports zero per day and no run-out forecast', () {
    final r = calc(budget: 100000, spent: 150000)!;
    expect(r.overspent, isTrue);
    expect(r.dailyCents, 0);
    expect(r.remainingCents, -50000);
    expect(r.runsOutEarly, isFalse);
  });

  test('only applies to the month in progress', () {
    expect(
      SafeToSpend.forMonth(
        today: today,
        period: DateTime(2026, 11),
        incomeCents: 1,
        expenseCents: 0,
        budgetCents: 1,
      ),
      isNull,
    );
  });

  testWidgets('dashboard shows Safe to spend and keeps charts collapsed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(384, 832);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = FakeFinanceStore(now: DateTime(2026, 10, 15));
    await tester.pumpWidget(FinancialCopilotApp(store: store));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'ui@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'testpassword');
    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('safe-to-spend')), findsOneWidget);
    expect(find.text('Safe to spend today'.toUpperCase()), findsOneWidget);
    expect(find.byKey(const ValueKey('spending-donut')), findsNothing);

    await tester.ensureVisible(find.text('Show charts'));
    await tester.tap(find.text('Show charts'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('spending-donut')), findsOneWidget);
    expect(find.text('Hide charts'), findsOneWidget);

    // A past month has no daily allowance.
    await store.shiftMonth(-1);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('safe-to-spend')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
