import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import '../core/services/finance_repository.dart';
import '../core/services/google_auth.dart';
import '../models/finance_transaction.dart';
import '../models/account_currency.dart';

/// Constructor-injected state; financial results come from the API.
class FinanceStore extends ChangeNotifier {
  FinanceStore({
    DateTime? now,
    FinanceRepository? repository,
    GoogleIdToken? googleSignIn,
  }) : _today = now ?? DateTime.now(),
       repository = repository ?? FinanceRepository(),
       _googleSignIn = googleSignIn ?? googleIdToken {
    _period = DateTime(_today.year, _today.month);
    this.repository.api.onUnauthorized = _expire;
  }
  final FinanceRepository repository;
  final GoogleIdToken _googleSignIn;
  final DateTime _today;
  late DateTime _period;
  List<FinanceTransaction> _transactions = [];
  List<FinanceTransaction> _recent = [];
  List<Map<String, dynamic>> _categories = [];
  Map<String, int> _budgets = {};
  Map<String, dynamic> _dashboard = {};
  String fullName = '';
  String email = '';
  AccountCurrency currency = AccountCurrency.pkr;
  bool authenticated = false;
  bool loading = false;
  bool saving = false;
  String? error;
  int _revision = 0;
  bool _disposed = false;
  DateTime get period => _period;
  DateTime get today => _today;
  List<String> get expenseCategories => _categoryNames('expense');
  List<String> get incomeCategories => _categoryNames('income');
  List<String> _categoryNames(String type) => _categories
      .where((e) => e['type'] == type)
      .map((e) => e['name'] as String)
      .toList();
  Map<String, int> get budgets => Map.unmodifiable({
    for (final c in expenseCategories) c: _budgets[c] ?? 0,
  });
  List<FinanceTransaction> get transactions => List.unmodifiable(_transactions);
  List<FinanceTransaction> get recentTransactions => List.unmodifiable(_recent);
  List<FinanceTransaction> get monthlyTransactions => transactions
      .where((t) => t.date.year == period.year && t.date.month == period.month)
      .toList();
  int get income => _dashboard['monthly_income_cents'] as int? ?? 0;
  int get expenses => _dashboard['monthly_expenses_cents'] as int? ?? 0;
  int get balance => _dashboard['balance_cents'] as int? ?? 0;
  int get budget => _dashboard['monthly_budget_cents'] as int? ?? 0;
  int get remainingBudget => _dashboard['remaining_budget_cents'] as int? ?? 0;
  int spentIn(String category) => categoryAmount(category);
  int categoryAmount(String category, {bool income = false}) {
    for (final row in (_dashboard['categories'] as List? ?? [])) {
      if (row['category'] == category &&
          row['type'] == (income ? 'income' : 'expense')) {
        return row['amount_cents'] as int;
      }
    }
    return 0;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _profile(Map<String, dynamic> user) {
    fullName = user['full_name'] as String;
    email = user['email'] as String;
    currency = AccountCurrency.fromCode(user['currency_code'] as String?);
    authenticated = true;
  }

  String get serverAddress => repository.serverAddress;
  bool get usingDefaultServer => repository.usingDefaultServer;
  Future<void> checkServer(String url) => repository.checkServer(url);

  /// Switches the API server; reloads data if signed in.
  Future<void> setServerAddress(String? url) async {
    await repository.saveServerAddress(url);
    _notify();
    if (authenticated) await refresh();
  }

  Future<bool> restoreSession() async {
    await repository.loadServerAddress();
    try {
      final user = await repository.restore();
      if (user == null) return false;
      _profile(user);
      await refresh();
      return authenticated;
    } on ApiException catch (e) {
      if (e.status == 401) return false;
      rethrow;
    }
  }

  Future<void> login(String email, String password) async {
    _profile(await repository.authenticate(email, password));
    await refresh();
  }

  /// "Continue with Google". Returns false when the user closed Google's
  /// account chooser.
  Future<bool> loginWithGoogle() async {
    final clientId = await repository.googleClientId();
    final idToken = await _googleSignIn(clientId);
    if (idToken == null) return false;
    _profile(
      await repository.authenticateWithGoogle(
        idToken,
        currencyCode: currency.code,
      ),
    );
    await refresh();
    return true;
  }

  /// Creates the account. Throws [VerificationRequired] when the server
  /// emailed a code that must be entered first.
  Future<void> register(String name, String email, String password) async {
    _profile(await repository.authenticate(email, password, name: name));
    await refresh();
  }

  /// Enters the 6-digit email code; signs in when it matches.
  Future<void> verifyEmail(String email, String code) async {
    _profile(await repository.verifyEmail(email, code));
    await refresh();
  }

  Future<void> resendCode(String email) => repository.resendCode(email);

  Future<void> logout() async {
    if (saving) throw const ApiException('Please wait for the current save.');
    saving = true;
    _notify();
    try {
      await repository.logout();
      reset();
    } finally {
      saving = false;
      _notify();
    }
  }

  Future<void> updateCurrency(AccountCurrency selected) async {
    if (selected.code == currency.code) return;
    if (saving) throw const ApiException('Please wait for the current save.');
    saving = true;
    _notify();
    try {
      final profile = await repository.updateCurrency(selected.code);
      if (!authenticated || _disposed) return;
      _profile(profile);
      _notify();
      await refresh();
    } finally {
      saving = false;
      _notify();
    }
  }

  Future<void> _expire() async {
    reset();
    await repository.clearSession();
  }

  Future<void> refresh() async {
    if (!authenticated) return;
    final revision = ++_revision;
    final requestedPeriod = period;
    loading = true;
    error = null;
    _notify();
    try {
      final results = await Future.wait<dynamic>([
        repository.categories(),
        repository.transactions(),
        repository.dashboard(requestedPeriod),
        repository.budgets(requestedPeriod),
      ]);
      if (_disposed || revision != _revision || !authenticated) return;
      _categories = results[0] as List<Map<String, dynamic>>;
      _transactions = results[1] as List<FinanceTransaction>;
      _dashboard = results[2] as Map<String, dynamic>;
      _recent = (_dashboard['recent_transactions'] as List)
          .map((e) => FinanceTransaction.fromJson(e as Map<String, dynamic>))
          .toList();
      _budgets = {
        for (final b in (results[3] as Map<String, dynamic>)['budgets'] as List)
          if (b['category'] != null)
            b['category'] as String: b['amount_cents'] as int,
      };
    } catch (e) {
      if (revision == _revision) {
        error = e is ApiException
            ? e.message
            : 'Unable to load your finances. Please retry.';
      }
    } finally {
      if (revision == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> setPeriod(DateTime date) async {
    final normalized = DateTime(date.year, date.month);
    if (normalized == period ||
        normalized.year < 2000 ||
        normalized.year > 2100 ||
        saving) {
      return;
    }
    _period = normalized;
    _dashboard = {};
    _budgets = {};
    _recent = [];
    await refresh();
  }

  Future<void> shiftMonth(int delta) =>
      setPeriod(DateTime(period.year, period.month + delta));
  int _categoryId(String name, String type) {
    final match = _categories.where(
      (e) => e['name'] == name && e['type'] == type,
    );
    if (match.isEmpty) {
      throw const ApiException(
        'Choose a valid category. Refresh and try again.',
      );
    }
    return int.parse(match.first['id'].toString());
  }

  Future<void> _save(Future<void> Function() operation) async {
    if (saving) throw const ApiException('Please wait for the current save.');
    saving = true;
    _notify();
    try {
      await operation();
      await refresh();
    } finally {
      saving = false;
      _notify();
    }
  }

  Future<void> updateBudget(String category, int limitCents) => _save(
    () => repository.saveBudget(
      _categoryId(category, 'expense'),
      limitCents,
      period,
    ),
  );
  Future<void> addTransaction(FinanceTransaction transaction) => _save(
    () => repository.saveTransaction(
      transaction,
      _categoryId(transaction.category, transaction.type.name),
      editing: false,
    ),
  );
  Future<void> updateTransaction(FinanceTransaction transaction) => _save(
    () => repository.saveTransaction(
      transaction,
      _categoryId(transaction.category, transaction.type.name),
      editing: true,
    ),
  );

  /// Sends a question to the money assistant (see FinanceRepository).
  Future<String> askAssistant(
    String message, {
    required String language,
    List<Map<String, String>> history = const [],
  }) => repository.askAssistant(message, language: language, history: history);

  /// Turns a spoken sentence into a draft for the add-transaction form.
  Future<TransactionDraft> parseTransaction(String text) =>
      repository.parseTransaction(text, today: DateTime.now());

  Future<void> removeTransaction(String id) =>
      _save(() => repository.deleteTransaction(id));
  void reset() {
    ++_revision;
    authenticated = false;
    loading = false;
    error = null;
    fullName = '';
    email = '';
    currency = AccountCurrency.pkr;
    _transactions = [];
    _categories = [];
    _dashboard = {};
    _budgets = {};
    _recent = [];
    _period = DateTime(today.year, today.month);
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_revision;
    repository.dispose();
    super.dispose();
  }
}
