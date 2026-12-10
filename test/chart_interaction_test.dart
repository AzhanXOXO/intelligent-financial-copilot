import 'fixtures/fake_finance_store.dart';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/core/theme/app_theme.dart';
import 'package:intelligent_financial_copilot/features/dashboard/spending_chart.dart';
import 'package:intelligent_financial_copilot/shared/widgets/motion.dart';

void main() {
  testWidgets(
    'Chart taps persist, type changes reset selection, and monthly data stays accurate',
    (tester) async {
      tester.view.physicalSize = const Size(412, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = FakeFinanceStore(now: DateTime(2026, 10, 5));
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AnimatedBuilder(
            animation: store,
            builder: (context, _) => Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: SpendingChart(store: store),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      AnimatedMoney amount() => tester.widget<AnimatedMoney>(
        find.byKey(const ValueKey('chart-center-amount')),
      );
      expect(amount().cents, store.expenses);
      final ring = find.byKey(const ValueKey('spending-donut'));
      await tester.tapAt(tester.getCenter(ring) + const Offset(85, 0));
      await tester.pumpAndSettle();
      expect(amount().cents, store.spentIn('Housing'));
      expect(tester.widget<PieChart>(ring).data.sections.first.radius, 30);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('See transactions'), findsOneWidget);
      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();
      expect(amount().cents, store.income);
      expect(find.byTooltip('Clear category selection'), findsNothing);
      await tester.tap(find.text('Expenses'));
      await tester.pumpAndSettle();
      final housing = find.byKey(const ValueKey('chart-category-Housing'));
      await tester.tap(housing);
      await tester.pumpAndSettle();
      await tester.tap(housing);
      await tester.pump();
      // Sample the bounce's overshoot frame, not just the final settled frame.
      await tester.pump(const Duration(milliseconds: 220));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      store.shiftMonth(-1);
      await tester.pumpAndSettle();
      expect(amount().cents, store.expenses);
      await tester.tap(
        find.byKey(const ValueKey('chart-category-Food & dining')),
      );
      await tester.pumpAndSettle();
      expect(amount().cents, store.spentIn('Food & dining'));
      await tester.tap(find.text('See transactions'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close category details'), findsOneWidget);
      await tester.tap(find.byTooltip('Close category details'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('chart-pages')),
        const Offset(-300, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Monthly cash flow'), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chart-view-0')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('chart-category-Food & dining')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
