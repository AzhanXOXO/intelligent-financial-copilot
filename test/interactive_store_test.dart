import 'fixtures/fake_finance_store.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/models/finance_transaction.dart';

void main() {
  test('Month selection and edited budget limits remain independent', () {
    final store = FakeFinanceStore(now: DateTime(2026, 10, 5));
    addTearDown(store.dispose);
    expect(store.transactions.length, 21);
    final balance = store.balance;
    store.updateBudget('Food & dining', 80000);
    expect(store.budgets['Food & dining'], 80000);
    final currentBudget = store.budget;
    store.shiftMonth(-1);
    expect(store.period, DateTime(2026, 9));
    expect(store.monthlyTransactions.length, 7);
    expect(store.balance, balance);
    expect(store.budgets['Food & dining'], 60000);
    expect(store.income, 699000);
    store.shiftMonth(1);
    expect(store.budget, currentBudget);
    store.updateBudget('Food & dining', 0);
    expect(store.budgets['Food & dining'], 80000);
  });
  test('Editing a transaction replaces it and recalculates totals', () {
    final store = FakeFinanceStore(now: DateTime(2026, 10, 5));
    addTearDown(store.dispose);
    final original = store.transactions.firstWhere((item) => item.id == '3');
    final originalExpenses = store.expenses;
    final originalCount = store.transactions.length;
    store.updateTransaction(
      FinanceTransaction(
        id: original.id,
        type: TransactionType.expense,
        amountCents: 12000,
        category: 'Shopping',
        description: 'Updated groceries',
        date: original.date,
      ),
    );
    expect(store.transactions.length, originalCount);
    expect(store.expenses, originalExpenses - original.amountCents + 12000);
    expect(
      store.transactions
          .where((item) => item.id == original.id)
          .single
          .description,
      'Updated groceries',
    );
    store.removeTransaction(original.id);
    expect(store.transactions.length, originalCount - 1);
    store.addTransaction(original);
    expect(store.transactions.length, originalCount);
    store.reset();
    expect(store.budgets['Food & dining'], 60000);
  });
}
