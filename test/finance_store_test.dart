import 'fixtures/fake_finance_store.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/models/finance_transaction.dart';

void main() {
  test('Income, expenses, monthly budgets and reset stay consistent', () {
    final store = FakeFinanceStore(now: DateTime(2026, 10, 3));
    addTearDown(store.dispose);
    final originalBalance = store.balance;
    final originalCount = store.transactions.length;
    final originalExpenses = store.expenses;
    final originalRemaining = store.remainingBudget;
    var notifications = 0;
    store.addListener(() => notifications++);
    store.addTransaction(
      FinanceTransaction(
        id: 'test',
        type: TransactionType.expense,
        amountCents: 2550,
        category: 'Food & dining',
        description: 'Lunch',
        date: DateTime(2026, 10, 3),
      ),
    );
    expect(store.balance, originalBalance - 2550);
    expect(store.expenses, originalExpenses + 2550);
    expect(store.remainingBudget, originalRemaining - 2550);
    expect(store.spentIn('Food & dining'), 11200);
    store.addTransaction(
      FinanceTransaction(
        id: 'prior',
        type: TransactionType.income,
        amountCents: 5000,
        category: 'Salary',
        description: 'Prior month',
        date: DateTime(2026, 9, 1),
      ),
    );
    expect(store.balance, originalBalance - 2550 + 5000);
    expect(store.income, 705000);
    expect(notifications, 2);
    store.reset();
    expect(store.balance, originalBalance);
    expect(store.transactions.length, originalCount);
  });
}
