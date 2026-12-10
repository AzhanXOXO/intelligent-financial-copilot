import 'package:intelligent_financial_copilot/models/finance_transaction.dart';

abstract final class MockFinanceData {
  static List<FinanceTransaction> history(DateTime now) => [
    ...transactions(now),
    for (var month = 1; month <= 2; month++)
      for (final item in transactions(
        DateTime(now.year, now.month - month, 18),
      ))
        FinanceTransaction(
          id: 'history-$month-${item.id}',
          type: item.type,
          amountCents: item.isIncome
              ? item.amountCents - month * 3000
              : item.amountCents + month * 1500,
          category: item.category,
          description: item.description,
          date: item.date,
        ),
  ];
  static const expenseCategories = [
    'Housing',
    'Food & dining',
    'Shopping',
    'Transport',
    'Entertainment',
    'Health',
    'Other',
  ];
  static const incomeCategories = [
    'Salary',
    'Freelance',
    'Investment',
    'Other income',
  ];
  static const budgets = <String, int>{
    'Housing': 150000,
    'Food & dining': 60000,
    'Shopping': 45000,
    'Transport': 25000,
    'Entertainment': 20000,
    'Health': 20000,
    'Other': 10000,
  };

  static List<FinanceTransaction> transactions(DateTime now) => [
    FinanceTransaction(
      id: '1',
      type: TransactionType.income,
      amountCents: 620000,
      category: 'Salary',
      description: 'Monthly salary',
      date: DateTime(now.year, now.month, 1),
    ),
    FinanceTransaction(
      id: '2',
      type: TransactionType.expense,
      amountCents: 135000,
      category: 'Housing',
      description: 'Apartment rent',
      date: DateTime(now.year, now.month, 1),
    ),
    FinanceTransaction(
      id: '3',
      type: TransactionType.expense,
      amountCents: 8650,
      category: 'Food & dining',
      description: 'Weekly groceries',
      date: now,
    ),
    FinanceTransaction(
      id: '4',
      type: TransactionType.expense,
      amountCents: 12900,
      category: 'Shopping',
      description: 'Everyday essentials',
      date: now,
    ),
    FinanceTransaction(
      id: '5',
      type: TransactionType.expense,
      amountCents: 2450,
      category: 'Transport',
      description: 'City ride',
      date: now,
    ),
    FinanceTransaction(
      id: '6',
      type: TransactionType.income,
      amountCents: 85000,
      category: 'Freelance',
      description: 'Design project',
      date: now,
    ),
    FinanceTransaction(
      id: '7',
      type: TransactionType.expense,
      amountCents: 1599,
      category: 'Entertainment',
      description: 'Music subscription',
      date: DateTime(now.year, now.month, 1),
    ),
  ];
}
