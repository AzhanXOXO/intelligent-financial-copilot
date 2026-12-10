import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/app/glass_nav_bar.dart';
import 'package:intelligent_financial_copilot/l10n/strings_ar.dart';
import 'package:intelligent_financial_copilot/l10n/strings_ur.dart';

Future<void> openApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(384, 832);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(FinancialCopilotApp(store: FakeFinanceStore()));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<void> pickLanguage(WidgetTester tester, String nativeName) async {
  await tester.tap(find.byIcon(Icons.translate_rounded).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(nativeName).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('language can be chosen on the sign-in screen', (tester) async {
    await openApp(tester);
    expect(find.text('Welcome back.'), findsOneWidget);

    await pickLanguage(tester, 'Español');
    expect(find.text('Bienvenido de nuevo.'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);

    await pickLanguage(tester, 'العربية');
    expect(find.text(stringsAr['Welcome back.']!), findsOneWidget);
    final direction = tester.widget<Directionality>(
      find
          .ancestor(
            of: find.text(stringsAr['Welcome back.']!),
            matching: find.byType(Directionality),
          )
          .first,
    );
    expect(direction.textDirection, TextDirection.rtl);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every main screen works in Urdu, right to left', (tester) async {
    await openApp(tester);
    await pickLanguage(tester, 'اردو');
    await tester.enterText(find.byType(TextFormField).at(0), 'ui@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'testpassword');
    await tester.ensureVisible(find.text(stringsUr['Login']!));
    await tester.tap(find.text(stringsUr['Login']!));
    await tester.pumpAndSettle();

    expect(find.text(stringsUr['Your money at a glance']!), findsOneWidget);

    // In right-to-left the first tab (Dashboard) sits on the right, so a
    // slide from right to left moves through Transactions to Budget.
    final bar = tester.getRect(find.byType(SlidingGlassNavBar));
    final slot = bar.width / 4;
    final gesture = await tester.startGesture(
      Offset(bar.right - slot * .5, bar.center.dy),
    );
    for (var step = 1; step <= 10; step++) {
      await gesture.moveTo(
        Offset(bar.right - slot * (.5 + 2 * step / 10), bar.center.dy),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text(stringsUr['Make a little room.']!), findsOneWidget);

    await tester.tap(find.text(stringsUr['Transactions']!).last);
    await tester.pumpAndSettle();
    expect(find.text(stringsUr['Search transactions']!), findsOneWidget);

    await tester.tap(find.text(stringsUr['Profile']!).last);
    await tester.pumpAndSettle();
    expect(find.text(stringsUr['Your profile']!), findsOneWidget);
    expect(find.text('اردو'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
