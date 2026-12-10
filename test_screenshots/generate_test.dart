// Draws the documentation screenshots in docs/screenshots with demo data.
//
//   flutter test --update-goldens test_screenshots
//
// Uses the demo store (no server, no real account) and real fonts from the
// Flutter SDK and Windows, so it is meant to be run on a Windows machine.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/app/app.dart';
import 'package:intelligent_financial_copilot/core/formatters.dart';
import 'package:intelligent_financial_copilot/core/safe_to_spend.dart';
import 'package:intelligent_financial_copilot/core/theme/app_theme.dart';
import 'package:intelligent_financial_copilot/l10n/l10n.dart';

import '../test/fixtures/fake_finance_store.dart';

final _sdkFonts =
    '${File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path}'
    r'\artifacts\material_fonts';
const _winFonts = r'C:\Windows\Fonts';

Future<void> _load(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
    );
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  var sdk = _sdkFonts;
  if (!Directory(sdk).existsSync()) {
    // Fallback: find the Flutter SDK from the PATH.
    final flutter = Platform.environment['PATH']!
        .split(';')
        .firstWhere((p) => File('$p\\flutter.bat').existsSync());
    sdk = '$flutter\\cache\\artifacts\\material_fonts';
  }
  await _load('Roboto', [
    for (final w in ['regular', 'medium', 'bold']) '$sdk\\roboto-$w.ttf',
  ]);
  await _load('MaterialIcons', ['$sdk\\materialicons-regular.otf']);
  await _load('Segoe UI', [
    for (final f in ['segoeui', 'seguisb', 'segoeuib']) '$_winFonts\\$f.ttf',
  ]);
  await _load('Segoe UI Emoji', ['$_winFonts\\seguiemj.ttf']);
}

late AppLanguage _language;
String _t(String english) => translate(english, _language.code);

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../docs/screenshots/$name.png'),
  );
}

Future<void> _openApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  _store = FakeFinanceStore();
  await tester.pumpWidget(FinancialCopilotApp(store: _store));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

late FakeFinanceStore _store;

Future<void> _pickLanguage(WidgetTester tester, {bool shot = false}) async {
  await tester.tap(find.byIcon(Icons.translate_rounded).first);
  await tester.pumpAndSettle();
  if (shot) await _shot(tester, 'language_picker');
  await tester.tap(find.text(_language.nativeName).last);
  await tester.pumpAndSettle();
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'alex@example.com');
  await tester.enterText(find.byType(TextFormField).at(1), 'demo-password');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(_t('Login')));
  await tester.tap(find.text(_t('Login')));
  await tester.pumpAndSettle();
}

/// A sample assistant answer built from the demo figures. The real answer
/// comes from Gemini and is worded differently each time.
String _sampleReply(FakeFinanceStore store) {
  final safe = SafeToSpend.forMonth(
    today: store.today,
    period: store.period,
    incomeCents: store.income,
    expenseCents: store.expenses,
    budgetCents: store.budget,
  )!;
  String m(int cents) => money(cents, currency: store.currency);
  final top = [...store.expenseCategories]
    ..sort((a, b) => store.spentIn(b).compareTo(store.spentIn(a)));
  final left = m(safe.remainingCents);
  final days = safe.daysLeft;
  final daily = m(safe.dailyCents);
  final category = _t(top.first);
  if (_language == AppLanguage.ur) {
    return 'آپ کے بجٹ میں $left باقی ہیں اور مہینے کے $days دن باقی ہیں۔\n'
        '$left ÷ $days دن = تقریباً $daily روزانہ۔\n\n'
        'مشورے:\n'
        '• سب سے زیادہ خرچ $category پر ہے، اسے 10٪ کم کرنے کی کوشش کریں۔\n'
        '• آمدنی آتے ہی پہلے بچت الگ کر لیں۔';
  }
  return 'You have $left left in your budget and $days days to go.\n'
      '$left ÷ $days days = about $daily per day.\n\n'
      'Tips:\n'
      '• Your biggest cost is $category. Try trimming it by 10%.\n'
      '• Put savings aside first, as soon as money comes in.';
}

Future<void> _assistant(WidgetTester tester, FakeFinanceStore store) async {
  final card = find.byKey(const ValueKey('ask-copilot-card'));
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
  final p = _language.code;
  await _shot(tester, '${p}_08_assistant');
  store.assistantReply = (_) => _sampleReply(store);
  await tester.tap(find.text(_t('How much can I spend each day?')));
  await tester.pumpAndSettle();
  await _shot(tester, '${p}_09_assistant_chat');
  await _back(tester);
  await tester.pumpAndSettle();
}

/// Back that works in every language (the Back tooltip is translated).
Future<void> _back(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
  await tester.pumpAndSettle();
}

Future<void> _tab(WidgetTester tester, String english) async {
  await tester.tap(find.text(_t(english)).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    AppTheme.fontFamily = 'Roboto';
    AppTheme.fontFamilyFallback = ['Segoe UI', 'Segoe UI Emoji'];
  });

  for (final language in AppLanguage.values) {
    testWidgets('screenshots in ${language.englishName}', (tester) async {
      _language = language;
      final p = language.code;
      await _openApp(tester);
      if (language == AppLanguage.en) {
        await _shot(tester, '${p}_00_login');
        await _pickLanguage(tester, shot: true);
      } else {
        await _pickLanguage(tester);
        await _shot(tester, '${p}_00_login');
      }
      await _signIn(tester);
      await _shot(tester, '${p}_01_dashboard');

      // The chart and recent activity further down the dashboard.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -620));
      await _shot(tester, '${p}_01b_dashboard_more');
      await tester.tap(find.text(_t('Show charts')));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -520));
      await _shot(tester, '${p}_01c_dashboard_charts');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
      await tester.pumpAndSettle();

      await _tab(tester, 'Transactions');
      await _shot(tester, '${p}_02_transactions');
      await _tab(tester, 'Budget');
      await _shot(tester, '${p}_03_budget');
      await _tab(tester, 'Profile');
      await _shot(tester, '${p}_04_profile');

      await _tab(tester, 'Dashboard');
      await tester.tap(find.text(_t('Add')).last);
      await tester.pumpAndSettle();
      await _shot(tester, '${p}_05_add_transaction');
      await _back(tester);
      await tester.pumpAndSettle();

      if (language == AppLanguage.en || language == AppLanguage.ur) {
        await _assistant(tester, _store);
      }

      if (language == AppLanguage.en) {
        await tester.tap(find.byTooltip(_t('Switch to dark mode')));
        await _shot(tester, '${p}_06_dashboard_dark');
        await _tab(tester, 'Budget');
        await _shot(tester, '${p}_07_budget_dark');
      }
    });
  }
}
