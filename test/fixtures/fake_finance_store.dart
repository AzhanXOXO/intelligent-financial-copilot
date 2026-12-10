// ignore_for_file: annotate_overrides, overridden_fields
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

import 'mock_finance_data.dart';

import 'package:intelligent_financial_copilot/models/finance_transaction.dart';

/// Session-only demo state. No credentials or financial data are persisted.
class FakeFinanceStore extends FinanceStore {
  FakeFinanceStore({super.now}) : _today = now ?? DateTime.now() {
    _period = DateTime(_today.year, _today.month);
    _transactions = MockFinanceData.history(_today);
    authenticated = true;
  }
  final DateTime _today;
  late DateTime _period;
  late List<FinanceTransaction> _transactions;
  final Map<String, Map<String, int>> _monthlyBudgets = {};
  String fullName = 'Alex Morgan';
  String email = 'alex@example.com';
  static const openingBalanceCents = 850000;

  DateTime get period => _period;
  DateTime get today => _today;
  String get _periodKey => '${_period.year}-${_period.month}';
  Map<String, int> get budgets =>
      Map.unmodifiable(_monthlyBudgets[_periodKey] ?? MockFinanceData.budgets);
  List<FinanceTransaction> get transactions => List.unmodifiable(
    [..._transactions]..sort((a, b) => b.date.compareTo(a.date)),
  );
  List<FinanceTransaction> get monthlyTransactions => transactions
      .where(
        (t) => t.date.year == _period.year && t.date.month == _period.month,
      )
      .toList();
  int get income => monthlyTransactions
      .where((t) => t.isIncome)
      .fold(0, (sum, t) => sum + t.amountCents);
  int get expenses => monthlyTransactions
      .where((t) => !t.isIncome)
      .fold(0, (sum, t) => sum + t.amountCents);
  int get balance =>
      openingBalanceCents +
      _transactions.fold<int>(
        0,
        (sum, t) => sum + (t.isIncome ? t.amountCents : -t.amountCents),
      );
  int get budget => budgets.values.fold(0, (a, b) => a + b);
  int get remainingBudget => budget - expenses;
  int spentIn(String category) => monthlyTransactions
      .where((t) => !t.isIncome && t.category == category)
      .fold(0, (sum, t) => sum + t.amountCents);

  Future<void> setPeriod(DateTime date) async {
    final normalized = DateTime(date.year, date.month);
    if (normalized == _period) return;
    _period = normalized;
    notifyListeners();
  }

  Future<void> shiftMonth(int delta) =>
      setPeriod(DateTime(_period.year, _period.month + delta));
  Future<void> updateBudget(String category, int limitCents) async {
    if (!MockFinanceData.expenseCategories.contains(category) ||
        limitCents <= 0) {
      return;
    }
    final limits = _monthlyBudgets.putIfAbsent(
      _periodKey,
      () => Map.of(MockFinanceData.budgets),
    );
    limits[category] = limitCents;
    notifyListeners();
  }

  Future<void> addTransaction(FinanceTransaction transaction) async {
    if (_transactions.any((item) => item.id == transaction.id)) return;
    _transactions.add(transaction);
    notifyListeners();
  }

  Future<void> updateTransaction(FinanceTransaction transaction) async {
    final index = _transactions.indexWhere((item) => item.id == transaction.id);
    if (index < 0) return;
    _transactions[index] = transaction;
    notifyListeners();
  }

  Future<void> removeTransaction(String id) async {
    _transactions.removeWhere((transaction) => transaction.id == id);
    notifyListeners();
  }

  void setProfile({required String name, required String emailAddress}) {
    fullName = name.trim();
    email = emailAddress.trim();
    notifyListeners();
  }

  void reset() {
    _period = DateTime(_today.year, _today.month);
    _transactions = MockFinanceData.history(_today);
    authenticated = true;
    _monthlyBudgets.clear();
    fullName = 'Alex Morgan';
    email = 'alex@example.com';
    notifyListeners();
  }

  List<String> get expenseCategories => MockFinanceData.expenseCategories;
  List<String> get incomeCategories => MockFinanceData.incomeCategories;
  List<FinanceTransaction> get recentTransactions =>
      monthlyTransactions.take(5).toList();
  int categoryAmount(String category, {bool income = false}) =>
      monthlyTransactions
          .where((t) => t.category == category && t.isIncome == income)
          .fold(0, (sum, t) => sum + t.amountCents);
  Future<bool> restoreSession() async {
    authenticated = false;
    return false;
  }

  Future<void> login(String email, String password) async {
    authenticated = true;
    setProfile(name: 'Alex Morgan', emailAddress: email);
  }

  int googleSignIns = 0;

  Future<bool> loginWithGoogle() async {
    googleSignIns++;
    authenticated = true;
    setProfile(name: 'Google User', emailAddress: 'g@example.test');
    return true;
  }

  Future<void> register(String name, String email, String password) async {
    authenticated = true;
    setProfile(name: name, emailAddress: email);
  }

  Future<void> refresh() async {
    notifyListeners();
  }

  /// Questions sent to the assistant, with the history and language used.
  final assistantCalls = <({String message, String language, int turns})>[];

  /// Set to make the next assistant call fail with this exception.
  Object? assistantError;

  /// Optional canned answer (the screenshot generator uses it).
  String Function(String message)? assistantReply;

  Future<String> askAssistant(
    String message, {
    required String language,
    List<Map<String, String>> history = const [],
  }) async {
    assistantCalls.add((
      message: message,
      language: language,
      turns: history.length,
    ));
    final error = assistantError;
    if (error != null) {
      assistantError = null;
      throw error;
    }
    return assistantReply?.call(message) ??
        'Save 10% of income first. Answer ${assistantCalls.length}.';
  }

  /// Sentences sent for voice entry, and the draft to answer with.
  final parsedSentences = <String>[];
  TransactionDraft? nextDraft;
  Object? parseError;

  Future<TransactionDraft> parseTransaction(String text) async {
    parsedSentences.add(text);
    final error = parseError;
    if (error != null) {
      parseError = null;
      throw error;
    }
    return nextDraft ??
        TransactionDraft(
          type: TransactionType.expense,
          amountCents: 45000,
          category: 'Food & dining',
          description: 'Lunch',
          date: _today,
        );
  }

  Future<void> logout() async {
    reset();
    authenticated = false;
    notifyListeners();
  }
}
