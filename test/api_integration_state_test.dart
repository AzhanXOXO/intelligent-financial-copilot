import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/models/finance_transaction.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

class MemoryVault implements TokenVault {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String token) async {
    this.token = token;
  }

  @override
  Future<void> clear() async {
    token = null;
  }
}

http.Response ok(dynamic data) => http.Response(
  jsonEncode({'success': true, 'message': 'OK', 'data': data}),
  200,
);
const user = {'id': 1, 'full_name': 'API User', 'email': 'api@example.test'};
Map<String, dynamic> dashboard(int month) => {
  'monthly_income_cents': month * 100,
  'monthly_expenses_cents': 70,
  'balance_cents': 930,
  'monthly_budget_cents': 500,
  'remaining_budget_cents': 430,
  'categories': [
    {'category': 'Food', 'type': 'expense', 'amount_cents': 70},
  ],
  'recent_transactions': <dynamic>[],
};
http.Response financeResponse(http.Request request) {
  if (request.url.path.endsWith('me.php')) return ok(user);
  if (request.url.path.endsWith('categories/index.php')) {
    return ok([
      {'id': 1, 'name': 'Food', 'type': 'expense'},
    ]);
  }
  if (request.url.path.endsWith('transactions/index.php')) return ok([]);
  if (request.url.path.endsWith('budgets/index.php')) {
    return ok({
      'budgets': [
        {'category': 'Food', 'amount_cents': 500},
      ],
    });
  }
  return ok(dashboard(int.parse(request.url.queryParameters['month']!)));
}

void main() {
  test('API endpoints retain the backend directory with or without a trailing slash', () async {
    for (final base in [
      'http://192.0.2.1/intelligent_financial_copilot_api',
      'http://192.0.2.1/intelligent_financial_copilot_api/',
      ' http://192.0.2.1/intelligent_financial_copilot_api/ ',
    ]) {
      final paths = <String>[];
      final api = ApiClient(
        baseUrl: base,
        client: MockClient((request) async {
          paths.add(request.url.path);
          expect(request.url.host, '192.0.2.1');
          expect(request.headers['Authorization'], 'Bearer preserved-session');
          if (request.url.path.endsWith('dashboard/index.php')) {
            expect(request.url.queryParameters['month'], '10');
          }
          return ok(null);
        }),
      )..token = 'preserved-session';
      await api.request('auth/me.php');
      await api.request('auth/login.php', method: 'POST', body: {});
      await api.request('dashboard/index.php', query: {'month': '10'});
      expect(paths, [
        '/intelligent_financial_copilot_api/auth/me.php',
        '/intelligent_financial_copilot_api/auth/login.php',
        '/intelligent_financial_copilot_api/dashboard/index.php',
      ]);
      api.close();
    }
  });

  test(
    'HTTP rejects invalid JSON, backend errors, network errors and timeout',
    () async {
      for (final response in [
        http.Response('<html>error</html>', 502),
        http.Response('{}', 200),
        http.Response(
          '{"success":false,"message":"Invalid amount","data":null}',
          400,
        ),
      ]) {
        final api = ApiClient(client: MockClient((_) async => response));
        await expectLater(
          api.request('health.php'),
          throwsA(isA<ApiException>()),
        );
        api.close();
      }
      final offline = ApiClient(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        offline.request('health.php'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Cannot reach'),
          ),
        ),
      );
      offline.close();
      final timeout = ApiClient(
        timeout: const Duration(milliseconds: 1),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return ok(null);
        }),
      );
      await expectLater(
        timeout.request('health.php'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('too long'),
          ),
        ),
      );
      timeout.close();
    },
  );

  test(
    'restored session uses SQL results, and failed writes preserve state',
    () async {
      final vault = MemoryVault()..token = 'stored-session';
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer stored-session');
          if (request.method == 'POST') {
            return http.Response(
              '{"success":false,"message":"Invalid amount","data":null}',
              400,
            );
          }
          return financeResponse(request);
        }),
      );
      final store = FinanceStore(
        now: DateTime(2026, 10),
        repository: FinanceRepository(api: api, vault: vault),
      );
      addTearDown(store.dispose);
      expect(await store.restoreSession(), isTrue);
      expect(store.transactions, isEmpty);
      expect(
        store.income,
        1000,
      ); // Explicit server totals, not recomputed from this empty list.
      expect(store.expenses, 70);
      expect(store.balance, 930);
      expect(store.remainingBudget, 430);
      expect(store.spentIn('Food'), 70);
      await expectLater(
        store.addTransaction(
          FinanceTransaction(
            id: '',
            type: TransactionType.expense,
            amountCents: 1,
            category: 'Food',
            description: 'Test',
            date: DateTime(2026, 10, 5),
          ),
        ),
        throwsA(isA<ApiException>()),
      );
      expect(store.transactions, isEmpty);
      expect(store.saving, isFalse);
    },
  );

  test('401 clears secure token, identity and financial state', () async {
    var expired = false;
    final vault = MemoryVault()..token = 'old-session';
    final api = ApiClient(
      client: MockClient(
        (request) async => expired
            ? http.Response(
                '{"success":false,"message":"Session expired","data":null}',
                401,
              )
            : financeResponse(request),
      ),
    );
    final store = FinanceStore(
      repository: FinanceRepository(api: api, vault: vault),
    );
    addTearDown(store.dispose);
    await store.restoreSession();
    expired = true;
    await store.refresh();
    expect(store.authenticated, isFalse);
    expect(store.balance, 0);
    expect(store.email, isEmpty);
    expect(vault.token, isNull);
    expect(api.token, isNull);
  });

  test(
    'out-of-order month responses cannot replace the selected month',
    () async {
      final oldMonth = Completer<http.Response>();
      final vault = MemoryVault()..token = 'session';
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('dashboard/index.php') &&
              request.url.queryParameters['month'] == '9') {
            return oldMonth.future;
          }
          return financeResponse(request);
        }),
      );
      final store = FinanceStore(
        now: DateTime(2026, 10),
        repository: FinanceRepository(api: api, vault: vault),
      );
      addTearDown(store.dispose);
      await store.restoreSession();
      final pending = store.setPeriod(DateTime(2026, 9));
      await store.setPeriod(DateTime(2026, 8));
      oldMonth.complete(ok(dashboard(9)));
      await pending;
      expect(store.period, DateTime(2026, 8));
      expect(store.income, 800);
      expect(store.loading, isFalse);
    },
  );
}
