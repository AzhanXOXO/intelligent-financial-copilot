import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';
import 'package:intelligent_financial_copilot/core/currency_scope.dart';
import 'package:intelligent_financial_copilot/core/formatters.dart';
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/features/profile/currency_picker.dart';
import 'package:intelligent_financial_copilot/models/account_currency.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

import 'api_integration_state_test.dart' as fixtures;

void main() {
  test('exact currency formatting, grouping, signs, and legacy fallback', () {
    expect(AccountCurrency.supported.map((c) => c.code).toSet().length, 14);
    expect(AccountCurrency.fromCode(null), AccountCurrency.pkr);
    expect(AccountCurrency.fromCode('invalid'), AccountCurrency.pkr);
    expect(money(1250000), 'Rs. 12,500.00');
    expect(money(-1250050), '-Rs. 12,500.50');
    expect(money(0), 'Rs. 0.00');
    for (final pair in {
      'USD': r'$12,500.00',
      'GBP': '£12,500.00',
      'EUR': '€12,500.00',
      'AED': 'AED 12,500.00',
      'JPY': '¥12,500',
      'KWD': 'KWD 12,500.000',
    }.entries) {
      expect(
        money(1250000, currency: AccountCurrency.fromCode(pair.key)),
        pair.value,
      );
    }
    expect(
      money(1250075, currency: AccountCurrency.fromCode('JPY')),
      '¥12,500.75',
    );
    expect(money(9999999999999), 'Rs. 99,999,999,999.99');
    expect(money(1250000, compact: true), 'Rs. 12.5k');
  });

  test(
    'currency save, failure, restore and login preserve financial numbers',
    () async {
      var code = 'PKR';
      var reject = false;
      var writes = 0;
      final vault = fixtures.MemoryVault()..token = 'session';
      final api = ApiClient(
        client: MockClient((request) async {
          final profile = {...fixtures.user, 'currency_code': code};
          if (request.url.path.endsWith('update_currency.php')) {
            expect(request.method, 'PUT');
            expect(request.headers['Authorization'], 'Bearer session');
            if (reject) {
              return http.Response(
                '{"success":false,"message":"Unable to save","data":null}',
                500,
              );
            }
            writes++;
            code = (jsonDecode(request.body) as Map)['currency_code'] as String;
            return fixtures.ok({...profile, 'currency_code': code});
          }
          if (request.url.path.endsWith('me.php')) return fixtures.ok(profile);
          if (request.url.path.endsWith('login.php')) {
            return fixtures.ok({'user': profile, 'token': 'session'});
          }
          if (request.url.path.endsWith('logout.php')) return fixtures.ok(null);
          return fixtures.financeResponse(request);
        }),
      );
      final store = FinanceStore(
        repository: FinanceRepository(api: api, vault: vault),
      );
      addTearDown(store.dispose);
      await store.restoreSession();
      final before = [
        store.income,
        store.expenses,
        store.balance,
        store.budget,
        store.remainingBudget,
      ];
      expect(store.currency.code, 'PKR');
      await store.updateCurrency(AccountCurrency.fromCode('USD'));
      expect(store.currency.code, 'USD');
      expect([
        store.income,
        store.expenses,
        store.balance,
        store.budget,
        store.remainingBudget,
      ], before);
      await store.updateCurrency(AccountCurrency.fromCode('USD'));
      expect(writes, 1);
      reject = true;
      await expectLater(
        store.updateCurrency(AccountCurrency.fromCode('AED')),
        throwsA(isA<ApiException>()),
      );
      expect(store.currency.code, 'USD');
      expect(store.saving, isFalse);
      await store.logout();
      expect(store.currency.code, 'PKR');
      await store.login('api@example.test', 'private-test-password');
      expect(store.currency.code, 'USD');
      final restored = FinanceStore(
        repository: FinanceRepository(api: api, vault: vault),
      );
      expect(await restored.restoreSession(), isTrue);
      expect(restored.currency.code, 'USD');
      restored.dispose();
    },
  );

  testWidgets('currency projection updates existing amount widgets', (
    tester,
  ) async {
    final preference = ValueNotifier(AccountCurrency.pkr);
    addTearDown(preference.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: preference,
          builder: (_, value, child) =>
              CurrencyScope(currency: value, child: child!),
          child: Builder(builder: (context) => Text(context.money(1250000))),
        ),
      ),
    );
    expect(find.text('Rs. 12,500.00'), findsOneWidget);
    preference.value = AccountCurrency.fromCode('USD');
    await tester.pump();
    expect(find.text(r'$12,500.00'), findsOneWidget);
    expect(find.text('Rs. 12,500.00'), findsNothing);
  });

  testWidgets('currency search and selection fit narrow screen and keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    AccountCurrency? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showDialog<AccountCurrency>(
                  context: context,
                  builder: (_) =>
                      const CurrencyPicker(selected: AccountCurrency.pkr),
                );
              },
              child: const Text('Pick'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('currency-search')),
      'emirates',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.text('United Arab Emirates'), findsOneWidget);
    expect(find.text('Pakistan'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('currency-option-AED')));
    await tester.pumpAndSettle();
    expect(selected?.code, 'AED');
  });
}
