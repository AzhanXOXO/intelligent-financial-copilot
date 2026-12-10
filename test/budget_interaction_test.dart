import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/core/theme/app_theme.dart';
import 'package:intelligent_financial_copilot/features/budget/budget_screen.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

Future<void> _pumpBudget(
  WidgetTester tester,
  FinanceStore store, {
  Size size = const Size(412, 915),
  double textScale = 1,
  bool reducedMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reducedMotion);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: store,
            builder: (_, _) => BudgetScreen(store: store),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _editFoodLimit(WidgetTester tester) async {
  await _tapVisible(tester, find.byKey(const ValueKey('budget-tab-1')));
  await _tapVisible(
    tester,
    find.byKey(const ValueKey('budget-category-Food & dining')),
  );
  await _tapVisible(tester, find.text('Adjust limit'));
  expect(find.byType(Dialog), findsOneWidget);
  expect(
    find.descendant(
      of: find.byType(Dialog),
      matching: find.text('Food & dining'),
    ),
    findsOneWidget,
  );
}

void main() {
  testWidgets('Month arrows show the selected month and its sample spending', (
    tester,
  ) async {
    final store = FakeFinanceStore(now: DateTime(2026, 10, 5));
    addTearDown(store.dispose);
    final octoberExpenses = store.expenses;
    await _pumpBudget(tester, store);

    expect(find.text('October 2026'), findsOneWidget);
    await _tapVisible(tester, find.byTooltip('Previous budget month'));
    expect(store.period, DateTime(2026, 9));
    expect(find.text('September 2026'), findsOneWidget);
    expect(store.expenses, isNot(octoberExpenses));

    await _tapVisible(tester, find.byTooltip('Next budget month'));
    expect(store.period, DateTime(2026, 10));
    expect(store.expenses, octoberExpenses);
    expect(find.text('October 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Expanded category limit saves exact cents and changes the monthly total',
    (tester) async {
      final store = FakeFinanceStore(now: DateTime(2026, 10, 5));
      addTearDown(store.dispose);
      final originalLimit = store.budgets['Food & dining']!;
      final originalTotal = store.budget;
      final originalExpenses = store.expenses;
      await _pumpBudget(tester, store);
      await _editFoodLimit(tester);

      await tester.enterText(
        find.byKey(const ValueKey('budget-limit-amount')),
        '725.19',
      );
      await _tapVisible(tester, find.text('Save budget'));

      expect(find.byType(Dialog), findsNothing);
      expect(store.budgets['Food & dining'], 72519);
      expect(store.budget, originalTotal - originalLimit + 72519);
      expect(store.remainingBudget, store.budget - originalExpenses);
      expect(find.textContaining('budget updated'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // A category adjustment belongs to its selected month.
      store.shiftMonth(-1);
      await tester.pumpAndSettle();
      expect(store.budgets['Food & dining'], originalLimit);
      store.shiftMonth(1);
      await tester.pumpAndSettle();
      expect(store.budgets['Food & dining'], 72519);
    },
  );

  testWidgets(
    'Narrow large-text budget rejects invalid amounts without losing the plan',
    (tester) async {
      final store = FakeFinanceStore(now: DateTime(2026, 10, 5));
      addTearDown(store.dispose);
      final originalLimit = store.budgets['Food & dining'];
      final originalTotal = store.budget;
      await _pumpBudget(
        tester,
        store,
        size: const Size(360, 800),
        textScale: 1.4,
        reducedMotion: true,
      );
      await _editFoodLimit(tester);

      for (final invalidAmount in ['0', '-5', '12.345']) {
        await tester.enterText(
          find.byKey(const ValueKey('budget-limit-amount')),
          invalidAmount,
        );
        await _tapVisible(tester, find.text('Save budget'));
        expect(
          find.text('Enter a positive amount with up to 2 decimals'),
          findsOneWidget,
        );
        expect(find.byType(Dialog), findsOneWidget);
        expect(store.budgets['Food & dining'], originalLimit);
        expect(store.budget, originalTotal);
        expect(tester.takeException(), isNull);
      }

      await _tapVisible(tester, find.text('Keep current limit'));
      expect(find.byType(Dialog), findsNothing);
      await _tapVisible(tester, find.byKey(const ValueKey('budget-tab-0')));
      expect(find.text('Your daily guide'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
