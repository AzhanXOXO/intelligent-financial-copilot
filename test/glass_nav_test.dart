import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/app/glass_nav_bar.dart';

Future<void> signIn(WidgetTester tester) async {
  tester.view.physicalSize = const Size(384, 832);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(FinancialCopilotApp(store: FakeFinanceStore()));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), 'ui@example.test');
  await tester.enterText(find.byType(TextFormField).at(1), 'testpassword');
  await tester.ensureVisible(find.text('Login'));
  await tester.tap(find.text('Login'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sliding a finger along the glass bar opens the tab it ends on', (
    tester,
  ) async {
    await signIn(tester);
    final bar = find.byType(SlidingGlassNavBar);
    final rect = tester.getRect(bar);
    final slot = rect.width / 4;
    // Start on Dashboard, slide to the third slot (Budget) and lift.
    final gesture = await tester.startGesture(
      Offset(rect.left + slot * .5, rect.center.dy),
    );
    for (var step = 1; step <= 10; step++) {
      await gesture.moveTo(
        Offset(rect.left + slot * (.5 + 2 * step / 10), rect.center.dy),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Make a little room.'), findsOneWidget);

    // A plain tap still works.
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('each tab is announced as a selectable button', (tester) async {
    await signIn(tester);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Dashboard').last),
      matchesSemantics(
        label: 'Dashboard',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });
}
