import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/finance_transaction.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../api/server_address.dart';

abstract class TokenVault {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenVault implements TokenVault {
  final _storage = const FlutterSecureStorage();
  static const _key = 'ifc_session_token';
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// A shared HTTP client keeps auth and error handling consistent across services.
class FinanceRepository {
  FinanceRepository({
    ApiClient? api,
    TokenVault? vault,
    ServerAddressStore? serverStore,
  }) : api = api ?? ApiClient(),
       vault = vault ?? SecureTokenVault(),
       serverStore = serverStore ?? SecureServerAddressStore();
  final ApiClient api;
  final TokenVault vault;
  final ServerAddressStore serverStore;

  String get serverAddress => api.baseUrl;
  bool get usingDefaultServer =>
      api.baseUrl == normalizeServerAddress(ApiConfig.baseUrl);

  /// Applies a server address saved on this device, if any. Storage errors
  /// leave the built-in address in place.
  Future<void> loadServerAddress() async {
    try {
      final saved = await serverStore.read();
      final url = saved == null ? null : normalizeServerAddress(saved);
      if (url != null) api.baseUrl = url;
    } catch (_) {}
  }

  /// Checks that [url] answers like this app's API (health endpoint).
  Future<void> checkServer(String url) async {
    final probe = ApiClient(baseUrl: url, timeout: const Duration(seconds: 6));
    try {
      await probe.request('health.php');
    } finally {
      probe.close();
    }
  }

  /// Saves [url] as the server for this device, or restores the built-in
  /// address when [url] is null.
  Future<void> saveServerAddress(String? url) async {
    if (url == null) {
      api.baseUrl = ApiConfig.baseUrl;
      await serverStore.clear();
    } else {
      api.baseUrl = url;
      await serverStore.write(url);
    }
  }

  Future<Map<String, dynamic>> authenticate(
    String email,
    String password, {
    String? name,
  }) async {
    final address = email.trim().toLowerCase();
    final Map<String, dynamic> data;
    try {
      data = await api.request(
        'auth/${name == null ? 'login' : 'register'}.php',
        method: 'POST',
        body: {
          'email': address,
          'password': password,
          if (name != null) 'full_name': name.trim(),
        },
      ) as Map<String, dynamic>;
    } on ApiException catch (e) {
      // The right password, but the email code was never entered.
      if (name == null && e.status == 403) {
        throw VerificationRequired(address, e.message);
      }
      rethrow;
    }
    if (data['verification_required'] == true) {
      throw VerificationRequired(
        data['email'] as String? ?? address,
        'We sent a 6-digit code to your email.',
      );
    }
    return _signIn(data);
  }

  /// Checks the 6-digit code from the email and signs in.
  Future<Map<String, dynamic>> verifyEmail(String email, String code) async =>
      _signIn(
        await api.request(
          'auth/verify_email.php',
          method: 'POST',
          body: {'email': email, 'code': code},
        ) as Map<String, dynamic>,
      );

  /// Emails a new code (the server waits a minute between emails).
  Future<void> resendCode(String email) => api.request(
    'auth/resend_code.php',
    method: 'POST',
    body: {'email': email},
  );

  Future<Map<String, dynamic>> _signIn(Map<String, dynamic> data) async {
    final token = data['token'] as String;
    await vault.write(token);
    api.token = token;
    return data['user'] as Map<String, dynamic>;
  }

  /// The Google Web client ID set on the server (config/google.php).
  Future<String> googleClientId() async =>
      (await api.request('auth/google.php')
              as Map<String, dynamic>)['client_id']
          as String;

  /// Signs in (or creates the account) with a Google ID token.
  Future<Map<String, dynamic>> authenticateWithGoogle(
    String idToken, {
    required String currencyCode,
  }) async {
    final data = await api.request(
      'auth/google.php',
      method: 'POST',
      body: {'id_token': idToken, 'currency_code': currencyCode},
    ) as Map<String, dynamic>;
    final token = data['token'] as String;
    await vault.write(token);
    api.token = token;
    return data['user'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>?> restore() async {
    api.token = await vault.read();
    if (api.token == null) return null;
    return await api.request('auth/me.php') as Map<String, dynamic>;
  }

  Future<void> logout() async {
    try {
      await api.request('auth/logout.php', method: 'POST', body: {});
    } on ApiException catch (e) {
      if (e.status != 401) rethrow;
    }
    await clearSession();
  }

  Future<Map<String, dynamic>> updateCurrency(String code) async =>
      await api.request(
        'profile/update_currency.php',
        method: 'PUT',
        body: {'currency_code': code},
      ) as Map<String, dynamic>;

  Future<void> clearSession() async {
    api.token = null;
    await vault.clear();
  }

  Future<List<Map<String, dynamic>>> categories() async =>
      (await api.request('categories/index.php') as List)
          .cast<Map<String, dynamic>>();
  Future<List<FinanceTransaction>> transactions() async =>
      (await api.request('transactions/index.php') as List)
          .map((e) => FinanceTransaction.fromJson(e as Map<String, dynamic>))
          .toList();
  Map<String, String> _period(DateTime date) => {
    'month': '${date.month}',
    'year': '${date.year}',
  };
  Future<Map<String, dynamic>> dashboard(DateTime date) async =>
      await api.request('dashboard/index.php', query: _period(date))
          as Map<String, dynamic>;
  Future<Map<String, dynamic>> budgets(DateTime date) async =>
      await api.request('budgets/index.php', query: _period(date))
          as Map<String, dynamic>;
  Future<void> saveTransaction(
    FinanceTransaction item,
    int categoryId, {
    required bool editing,
  }) async {
    await api.request(
      'transactions/index.php',
      method: editing ? 'PUT' : 'POST',
      body: {
        if (editing) 'id': item.id,
        'type': item.type.name,
        'amount': decimalAmount(item.amountCents),
        'category_id': categoryId,
        'description': item.description,
        'transaction_date':
            '${item.date.year.toString().padLeft(4, '0')}-${item.date.month.toString().padLeft(2, '0')}-${item.date.day.toString().padLeft(2, '0')}',
      },
    );
  }

  Future<void> deleteTransaction(String id) async {
    await api.request(
      'transactions/index.php',
      method: 'DELETE',
      body: {'id': id},
    );
  }

  Future<void> saveBudget(int categoryId, int cents, DateTime date) async {
    await api.request(
      'budgets/index.php',
      method: 'PUT',
      body: {
        'category_id': categoryId,
        'amount': decimalAmount(cents),
        'month': date.month,
        'year': date.year,
      },
    );
  }

  /// Asks the money assistant on the server. [history] holds earlier turns
  /// as {role: user|assistant, text}. The AI service can be slow, so this
  /// waits longer than other requests.
  Future<String> askAssistant(
    String message, {
    required String language,
    List<Map<String, String>> history = const [],
  }) async {
    final data = await api.request(
      'assistant/index.php',
      method: 'POST',
      body: {'message': message, 'language': language, 'history': history},
      timeout: const Duration(seconds: 45),
    ) as Map<String, dynamic>;
    return data['reply'] as String;
  }

  /// Turns a spoken sentence into a transaction draft (nothing is saved).
  Future<TransactionDraft> parseTransaction(
    String text, {
    required DateTime today,
  }) async {
    final data = await api.request(
      'assistant/parse.php',
      method: 'POST',
      body: {
        'text': text,
        'today':
            '${today.year.toString().padLeft(4, '0')}-'
            '${today.month.toString().padLeft(2, '0')}-'
            '${today.day.toString().padLeft(2, '0')}',
      },
      timeout: const Duration(seconds: 45),
    ) as Map<String, dynamic>;
    return TransactionDraft.fromJson(data);
  }

  void dispose() => api.close();
}

/// Thrown when an account must enter the code sent to [email] first.
class VerificationRequired implements Exception {
  const VerificationRequired(this.email, this.message);
  final String email;
  final String message;
  @override
  String toString() => message;
}

/// What the server understood from a spoken sentence. Missing parts are null
/// so the form leaves those fields for the user.
class TransactionDraft {
  const TransactionDraft({
    required this.type,
    this.amountCents,
    this.category,
    this.description = '',
    required this.date,
  });

  factory TransactionDraft.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'];
    final cents = amount is String
        ? (RegExp(r'^\d{1,8}\.\d{2}$').hasMatch(amount)
              ? int.parse(amount.replaceAll('.', ''))
              : null)
        : null;
    return TransactionDraft(
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      amountCents: cents != null && cents > 0 ? cents : null,
      category: json['category'] as String?,
      description: (json['description'] as String?)?.trim() ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
    );
  }

  final TransactionType type;
  final int? amountCents;
  final String? category;
  final String description;
  final DateTime date;
}

String decimalAmount(int cents) =>
    '${cents ~/ 100}.${(cents.abs() % 100).toString().padLeft(2, '0')}';
