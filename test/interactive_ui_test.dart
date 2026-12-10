import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/app/app_shell.dart';
import 'package:intelligent_financial_copilot/core/theme/app_theme.dart';
import 'package:intelligent_financial_copilot/features/transactions/add_transaction_screen.dart';

void main() {
  testWidgets(
    'Add another clears saved input and preserves the selected category',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = FakeFinanceStore();
      addTearDown(store.dispose);
      final originalCount = store.transactions.length;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AddTransactionScreen(store: store),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('amount-field')),
        '25.50',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food & dining').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Expense'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DropdownButtonFormField<String>>(
              find.byType(DropdownButtonFormField<String>),
            )
            .initialValue,
        'Food & dining',
      );
      await tester.enterText(
        find.byKey(const ValueKey('description-field')),
        'First lunch',
      );
      await tester.ensureVisible(find.text('Save transaction'));
      await tester.tap(find.text('Save transaction'));
      await tester.pumpAndSettle();
      expect(store.transactions.length, originalCount + 1);
      await tester.tap(find.text('Add another'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('amount-field')))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('description-field')),
            )
            .controller!
            .text,
        isEmpty,
      );
      await tester.ensureVisible(find.text('Save transaction'));
      await tester.tap(find.text('Save transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Add a short description'), findsOneWidget);
      expect(store.transactions.length, originalCount + 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Swipe navigation preserves search while edit updates one record',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = FakeFinanceStore();
      final theme = ValueNotifier(ThemeMode.light);
      addTearDown(store.dispose);
      addTearDown(theme.dispose);
      final count = store.transactions.length;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AppShell(store: store, themeMode: theme),
          routes: {
            '/add-transaction': (context) => AddTransactionScreen(
              store: store,
              transaction: store.transactions.firstWhere(
                (item) => item.id == '3',
              ),
            ),
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('main-sections')),
        const Offset(-340, 0),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Tap a transaction to see or edit it. Swipe it to delete.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).first, 'Weekly groceries');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dismiss-3')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transaction'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('amount-field')),
        '123.45',
      );
      await tester.enterText(
        find.byKey(const ValueKey('description-field')),
        'Fresh groceries',
      );
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Transaction updated'), findsOneWidget);
      expect(store.transactions.length, count);
      expect(
        store.transactions.firstWhere((item) => item.id == '3').amountCents,
        12345,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('dismiss-3')), findsNothing);
      expect(find.text('2 transactions · All dates'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Fresh groceries'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'zzz');
      await tester.pump(const Duration(milliseconds: 40));
      await tester.enterText(find.byType(TextField).first, 'Fresh');
      await tester.pumpAndSettle();
      expect(find.text('Fresh groceries'), findsOneWidget);
      await tester.tap(find.text('Budget').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transactions').last);
      await tester.pumpAndSettle();
      expect(find.text('Fresh groceries'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
