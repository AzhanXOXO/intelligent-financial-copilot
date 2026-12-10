import 'dart:convert';

import 'api_integration_state_test.dart' show MemoryVault, ok;
import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';
import 'package:intelligent_financial_copilot/core/services/finance_repository.dart';
import 'package:intelligent_financial_copilot/core/services/voice_input.dart';
import 'package:intelligent_financial_copilot/core/theme/app_theme.dart';
import 'package:intelligent_financial_copilot/features/transactions/add_transaction_screen.dart';
import 'package:intelligent_financial_copilot/models/finance_transaction.dart';

void main() {
  Future<FakeFinanceStore> open(
    WidgetTester tester, {
    required VoiceListener listen,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = FakeFinanceStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AddTransactionScreen(store: store, listen: listen),
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  String field(WidgetTester tester, String key) => tester
      .widget<TextFormField>(find.byKey(ValueKey(key)))
      .controller!
      .text;

  testWidgets('spoken income fills the form for review', (tester) async {
    String? locale;
    final store = await open(
      tester,
      listen: (localeId, onWords) async {
        locale = localeId;
        onWords('Ammi ne');
        return 'Ammi ne 5 hazaar bheje';
      },
    );
    store.nextDraft = TransactionDraft(
      type: TransactionType.income,
      amountCents: 500000,
      category: store.incomeCategories.first,
      description: 'Ammi ne paise bheje',
      date: DateTime.now().subtract(const Duration(days: 1)),
    );
    final before = store.transactions.length;

    await tester.tap(find.byKey(const ValueKey('voice-mic')));
    await tester.pumpAndSettle();

    expect(locale, 'en_US');
    expect(store.parsedSentences, ['Ammi ne 5 hazaar bheje']);
    expect(field(tester, 'amount-field'), '5000.00');
    expect(field(tester, 'description-field'), 'Ammi ne paise bheje');
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byType(DropdownButtonFormField<String>),
          )
          .initialValue,
      store.incomeCategories.first,
    );
    expect(find.text('“Ammi ne 5 hazaar bheje”'), findsOneWidget);
    // Nothing is saved until the user taps Save.
    expect(store.transactions.length, before);

    await tester.ensureVisible(find.text('Save transaction'));
    await tester.tap(find.text('Save transaction'));
    await tester.pumpAndSettle();
    expect(store.transactions.length, before + 1);
    expect(
      store.transactions.where((t) => t.amountCents == 500000).single.type,
      TransactionType.income,
    );
  });

  testWidgets('speech language can be switched to Urdu', (tester) async {
    String? locale;
    await open(
      tester,
      listen: (localeId, _) async {
        locale = localeId;
        return 'آج کھانے پر 450 خرچ کیے';
      },
    );
    await tester.tap(find.byKey(const ValueKey('voice-language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اردو').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('voice-mic')));
    await tester.pumpAndSettle();
    expect(locale, 'ur_PK');
    expect(field(tester, 'amount-field'), '450.00');
  });

  testWidgets('silence and server errors are explained, form untouched', (
    tester,
  ) async {
    var heard = <String?>[null, 'what is the weather'];
    final store = await open(
      tester,
      listen: (_, _) async => heard.removeAt(0),
    );
    await tester.tap(find.byKey(const ValueKey('voice-mic')));
    await tester.pumpAndSettle();
    expect(
      find.text('Nothing was heard. Tap the microphone and speak.'),
      findsOneWidget,
    );
    expect(store.parsedSentences, isEmpty);

    store.parseError = const ApiException(
      'That did not sound like a transaction. Try something like “I spent 500 on food today”.',
      422,
    );
    await tester.tap(find.byKey(const ValueKey('voice-mic')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('That did not sound like a transaction'),
      findsOneWidget,
    );
    expect(field(tester, 'amount-field'), isEmpty);
    heard = [];
  });

  test('repository sends the sentence and the phone date', () async {
    late Map<String, dynamic> sent;
    final client = MockClient((request) async {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      expect(request.url.path, endsWith('assistant/parse.php'));
      return ok({
        'type': 'expense',
        'amount': '200.00',
        'category': 'Transport',
        'description': 'Rickshaw',
        'date': '2026-12-10',
      });
    });
    final repository = FinanceRepository(
      api: ApiClient(client: client),
      vault: MemoryVault(),
    );
    final draft = await repository.parseTransaction(
      'kal rickshaw pe 200 lagay',
      today: DateTime(2026, 12, 11),
    );
    expect(sent, {'text': 'kal rickshaw pe 200 lagay', 'today': '2026-12-11'});
    expect(draft.type, TransactionType.expense);
    expect(draft.amountCents, 20000);
    expect(draft.category, 'Transport');
    expect(draft.date, DateTime(2026, 12, 10));
  });

  test('a draft without an amount leaves the amount empty', () {
    final draft = TransactionDraft.fromJson({
      'type': 'income',
      'amount': null,
      'category': 'Gift',
      'description': '',
      'date': 'not a date',
    });
    expect(draft.amountCents, isNull);
    expect(draft.type, TransactionType.income);
  });
}
