import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

import 'api_integration_state_test.dart' show MemoryVault, financeResponse, ok;
import 'fixtures/fake_finance_store.dart';

const _clientId = 'web-client.apps.googleusercontent.com';

void main() {
  late List<String> googleCalls;
  late Map<String, dynamic>? sentBody;
  late MemoryVault vault;

  FinanceStore storeWith({
    String? idToken = 'google-id-token',
    http.Response? configResponse,
  }) {
    googleCalls = [];
    sentBody = null;
    vault = MemoryVault();
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('auth/google.php')) {
          if (request.method == 'GET') {
            return configResponse ?? ok({'client_id': _clientId});
          }
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return ok({
            'token': 'a' * 64,
            'user': {
              'id': 7,
              'full_name': 'Google User',
              'email': 'g@example.test',
              'currency_code': 'PKR',
            },
          });
        }
        return financeResponse(request);
      }),
    );
    return FinanceStore(
      now: DateTime(2026, 10, 15),
      repository: FinanceRepository(api: api, vault: vault),
      googleSignIn: (clientId) async {
        googleCalls.add(clientId);
        return idToken;
      },
    );
  }

  test('Google sign-in sends the ID token and saves the session', () async {
    final store = storeWith();
    addTearDown(store.dispose);
    expect(await store.loginWithGoogle(), isTrue);
    expect(googleCalls, [_clientId]);
    expect(sentBody, {'id_token': 'google-id-token', 'currency_code': 'PKR'});
    expect(store.authenticated, isTrue);
    expect(store.fullName, 'Google User');
    expect(vault.token, 'a' * 64);
  });

  test('closing the Google chooser does not sign in', () async {
    final store = storeWith(idToken: null);
    addTearDown(store.dispose);
    expect(await store.loginWithGoogle(), isFalse);
    expect(sentBody, isNull);
    expect(store.authenticated, isFalse);
    expect(vault.token, isNull);
  });

  test(
    'a server without Google set up says so before opening Google',
    () async {
      final store = storeWith(
        configResponse: http.Response(
          '{"success":false,"message":"Google sign-in is not set up on the server yet.","data":null}',
          503,
        ),
      );
      addTearDown(store.dispose);
      await expectLater(
        store.loginWithGoogle(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Google sign-in is not set up on the server yet.',
          ),
        ),
      );
      expect(googleCalls, isEmpty);
      expect(store.authenticated, isFalse);
    },
  );

  testWidgets('Continue with Google on the sign-in screen opens the app', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(384, 832);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = FakeFinanceStore(now: DateTime(2026, 10, 15));
    await tester.pumpWidget(FinancialCopilotApp(store: store));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('google-sign-in'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(store.googleSignIns, 1);
    expect(store.authenticated, isTrue);
    expect(button, findsNothing);
    expect(find.text('Hello, Google 👋'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
