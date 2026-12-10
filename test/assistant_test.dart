import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/core/api/api_client.dart';

void main() {
  Future<FakeFinanceStore> openAssistant(WidgetTester tester) async {
    tester.view.physicalSize = const Size(384, 832);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = FakeFinanceStore(now: DateTime(2026, 10, 15));
    await tester.pumpWidget(FinancialCopilotApp(store: store));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'ui@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'testpassword');
    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('ask-copilot-card'));
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('suggestion chip asks the assistant and shows the reply', (
    tester,
  ) async {
    final store = await openAssistant(tester);
    expect(find.text('How much can I spend each day?'), findsOneWidget);

    await tester.tap(find.text('How much can I spend each day?'));
    await tester.pumpAndSettle();

    expect(
      store.assistantCalls.single.message,
      'How much can I spend each day?',
    );
    expect(store.assistantCalls.single.language, 'en');
    expect(store.assistantCalls.single.turns, 0);
    expect(find.text('Save 10% of income first. Answer 1.'), findsOneWidget);
    // Suggestions give way to the conversation.
    expect(find.text('Where is my money going?'), findsNothing);

    // A typed follow-up carries the earlier turns as history.
    await tester.enterText(
      find.byKey(const ValueKey('assistant-input')),
      'And for food?',
    );
    await tester.tap(find.byKey(const ValueKey('assistant-send')));
    await tester.pumpAndSettle();
    expect(store.assistantCalls.last.turns, 2);
    expect(find.text('Save 10% of income first. Answer 2.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a server error is shown with a working Try again button', (
    tester,
  ) async {
    final store = await openAssistant(tester);
    store.assistantError = const ApiException(
      'The assistant is busy right now. Try again in a minute.',
      429,
    );
    await tester.tap(find.text('Where is my money going?'));
    await tester.pumpAndSettle();
    expect(
      find.text('The assistant is busy right now. Try again in a minute.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(store.assistantCalls, hasLength(2));
    expect(store.assistantCalls.last.turns, 0);
    expect(find.text('Save 10% of income first. Answer 2.'), findsOneWidget);
    expect(find.text('Where is my money going?'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });
}
