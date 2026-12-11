import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/core/theme/app_theme.dart';
import 'package:intelligent_financial_copilot/features/auth/verify_email_screen.dart';
import 'package:intelligent_financial_copilot/l10n/l10n.dart';
import 'package:intelligent_financial_copilot/l10n/language_scope.dart';
import 'package:intelligent_financial_copilot/state/finance_store.dart';

import 'api_integration_state_test.dart' show MemoryVault, financeResponse, ok;

http.Response fail(String message, int status, [Object? data]) => http.Response(
  jsonEncode({'success': false, 'message': message, 'data': data}),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  late List<(String, Map<String, dynamic>)> calls;
  late MemoryVault vault;
  const user = {
    'id': 3,
    'full_name': 'New User',
    'email': 'new@example.test',
    'currency_code': 'PKR',
  };

  FinanceStore storeWith({bool verified = false}) {
    calls = [];
    vault = MemoryVault();
    final api = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;
        final body = request.body.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(request.body) as Map<String, dynamic>;
        if (path.contains('/auth/')) calls.add((path.split('/').last, body));
        if (path.endsWith('auth/register.php')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'We sent a 6-digit code to your email.',
              'data': {'verification_required': true, 'email': body['email']},
            }),
            202,
            headers: {'content-type': 'application/json'},
          );
        }
        if (path.endsWith('auth/login.php')) {
          return verified
              ? ok({'token': 'b' * 64, 'user': user})
              : fail(
                  'Verify your email first. Enter the code we sent you.',
                  403,
                  {'verification_required': true, 'email': body['email']},
                );
        }
        if (path.endsWith('auth/verify_email.php')) {
          return body['code'] == '123456'
              ? ok({'token': 'a' * 64, 'user': user})
              : fail('That code is not correct.', 400);
        }
        if (path.endsWith('auth/resend_code.php')) {
          return ok(null);
        }
        return financeResponse(request);
      }),
    );
    return FinanceStore(
      now: DateTime(2026, 10, 15),
      repository: FinanceRepository(api: api, vault: vault),
    );
  }

  test('sign up asks for the email code and does not sign in', () async {
    final store = storeWith();
    addTearDown(store.dispose);
    await expectLater(
      store.register('New User', ' New@Example.test ', 'testpassword'),
      throwsA(
        isA<VerificationRequired>().having(
          (e) => e.email,
          'email',
          'new@example.test',
        ),
      ),
    );
    expect(store.authenticated, isFalse);
    expect(vault.token, isNull);
  });

  test('an unverified login is sent to the code screen', () async {
    final store = storeWith();
    addTearDown(store.dispose);
    await expectLater(
      store.login('new@example.test', 'testpassword'),
      throwsA(isA<VerificationRequired>()),
    );
    expect(store.authenticated, isFalse);
  });

  test('the right code signs in and saves the session', () async {
    final store = storeWith();
    addTearDown(store.dispose);
    await expectLater(
      store.verifyEmail('new@example.test', '000000'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'That code is not correct.',
        ),
      ),
    );
    expect(store.authenticated, isFalse);
    await store.verifyEmail('new@example.test', '123456');
    expect(store.authenticated, isTrue);
    expect(store.fullName, 'New User');
    expect(vault.token, 'a' * 64);
  });

  testWidgets('code screen: wrong code, resend timer, then success', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = storeWith();
    addTearDown(store.dispose);
    final language = ValueNotifier(AppLanguage.en);
    addTearDown(language.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (_, child) => LanguageScope(language: language, child: child!),
        routes: {
          '/': (_) =>
              VerifyEmailScreen(store: store, email: 'new@example.test'),
          '/home': (_) => const Scaffold(body: Text('HOME')),
        },
      ),
    );
    await tester.pump();
    expect(
      find.text('We sent a 6-digit code to new@example.test.'),
      findsOneWidget,
    );

    // Resend waits a minute.
    final resend = find.byKey(const ValueKey('resend-code'));
    expect(tester.widget<TextButton>(resend).onPressed, isNull);
    expect(find.text('Resend code in 60s'), findsOneWidget);

    // Typing six digits checks the code at once.
    await tester.enterText(find.byKey(const ValueKey('otp-field')), '000000');
    await tester.pump();
    await tester.pump();
    expect(find.text('That code is not correct.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    expect(find.text('Resend code'), findsOneWidget);
    await tester.tap(resend);
    await tester.pump();
    expect(calls.where((c) => c.$1 == 'resend_code.php'), hasLength(1));
    expect(find.text('Resend code in 60s'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('otp-field')), '123456');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('HOME'), findsOneWidget);
    expect(store.authenticated, isTrue);
  });
}
