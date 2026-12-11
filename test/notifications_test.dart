import 'fixtures/fake_finance_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/core/services/notifications.dart';
import 'package:intelligent_financial_copilot/core/theme/app_theme.dart';
import 'package:intelligent_financial_copilot/features/profile/notification_settings.dart';
import 'package:intelligent_financial_copilot/models/finance_transaction.dart';

class FakeNotifier implements Notifier {
  bool allowed = true;
  final shown = <(int id, String title, String body)>[];
  final scheduled = <int, (TimeOfDay, String, String?)>{};
  @override
  Future<void> init({required void Function(String? payload) onTap}) async {}
  @override
  Future<bool> requestPermission() async => allowed;
  @override
  Future<void> show(
    int id,
    String title,
    String body, {
    String? payload,
  }) async => shown.add((id, title, body));
  @override
  Future<void> scheduleDaily(
    int id,
    TimeOfDay time,
    String title,
    String body, {
    String? payload,
  }) async => scheduled[id] = (time, title, payload);
  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
  @override
  Future<String?> launchPayload() async => null;
}

class MemorySettings implements SettingsStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  final today = DateTime(2026, 12, 15);
  late FakeNotifier notifier;
  late MemorySettings settings;
  late FakeFinanceStore store;
  var language = 'en';

  Future<AlertCenter> center() async {
    final alerts = AlertCenter(
      notifier: notifier,
      settings: settings,
      language: () => language,
      clock: () => today,
    );
    await alerts.start();
    return alerts;
  }

  setUp(() {
    notifier = FakeNotifier();
    settings = MemorySettings();
    store = FakeFinanceStore(now: today)..authenticated = true;
    language = 'en';
  });

  int spentOn(String category) => store.transactions
      .where(
        (t) =>
            t.type == TransactionType.expense &&
            t.category == category &&
            t.date.year == today.year &&
            t.date.month == today.month,
      )
      .fold(0, (sum, t) => sum + t.amountCents);

  Future<void> spend(String category, int cents) => store.addTransaction(
    FinanceTransaction(
      id: 'x$cents',
      type: TransactionType.expense,
      amountCents: cents,
      category: category,
      description: 'Test',
      date: today,
    ),
  );

  List<String> titlesFor(String category) => [
    for (final n in notifier.shown)
      if (n.$2.contains(category)) n.$2,
  ];

  test('a budget alerts once at 80% and once when it is used up', () async {
    final alerts = await center();
    final category = store.expenseCategories.first;
    final spent = spentOn(category);
    // Limit 10,000.00 above what is spent: well under 80%.
    final limit = spent + 1000000;
    await store.updateBudget(category, limit);
    await alerts.checkBudgets(store);
    expect(titlesFor(category), isEmpty);

    // Spend up to 85% of the limit.
    await spend(category, limit * 85 ~/ 100 - spent);
    await alerts.checkBudgets(store);
    await alerts.checkBudgets(store); // no repeat
    expect(titlesFor(category), ['85% of $category budget used']);

    await spend(category, limit);
    await alerts.checkBudgets(store);
    expect(titlesFor(category).last, 'Over budget: $category');
    expect(titlesFor(category), hasLength(2));

    // Remembered after a restart: nothing is shown again this month.
    final restarted = await center();
    notifier.shown.clear();
    await restarted.checkBudgets(store);
    expect(titlesFor(category), isEmpty);
  });

  test('no alerts when switched off or when viewing another month', () async {
    final alerts = await center();
    final category = store.expenseCategories.first;
    await store.updateBudget(category, 100);
    await alerts.setBudgetAlerts(false);
    await alerts.checkBudgets(store);
    expect(notifier.shown, isEmpty);

    await alerts.setBudgetAlerts(true);
    await store.setPeriod(DateTime(2026, 11));
    await alerts.checkBudgets(store);
    expect(notifier.shown, isEmpty);
  });

  test('alerts are written in the app language', () async {
    language = 'ur';
    final alerts = await center();
    final category = store.expenseCategories.first;
    await store.updateBudget(category, 100);
    await alerts.checkBudgets(store);
    expect(notifier.shown.first.$2, startsWith('بجٹ سے زیادہ'));
  });

  test('daily reminder: schedule, change time, turn off, permission', () async {
    final alerts = await center();
    expect(await alerts.setDailyReminder(true), isTrue);
    final reminder = notifier.scheduled[AlertCenter.reminderId]!;
    expect(reminder.$1, const TimeOfDay(hour: 21, minute: 0));
    expect(reminder.$2, 'Did you spend anything today?');
    expect(reminder.$3, AlertCenter.addPayload);

    await alerts.setDailyReminder(
      true,
      time: const TimeOfDay(hour: 20, minute: 30),
    );
    expect(
      notifier.scheduled[AlertCenter.reminderId]!.$1,
      const TimeOfDay(hour: 20, minute: 30),
    );

    language = 'es';
    await alerts.languageChanged();
    expect(
      notifier.scheduled[AlertCenter.reminderId]!.$2,
      '¿Gastaste algo hoy?',
    );

    await alerts.setDailyReminder(false);
    expect(notifier.scheduled, isEmpty);

    notifier.allowed = false;
    expect(await alerts.setDailyReminder(true), isFalse);
    expect(alerts.dailyReminder, isFalse);
    expect(notifier.scheduled, isEmpty);

    // Settings survive a restart.
    notifier.allowed = true;
    await alerts.setDailyReminder(
      true,
      time: const TimeOfDay(hour: 7, minute: 5),
    );
    final restarted = await center();
    expect(restarted.dailyReminder, isTrue);
    expect(restarted.reminderTime, const TimeOfDay(hour: 7, minute: 5));
  });

  testWidgets('profile card switches the reminder on', (tester) async {
    final alerts = await center();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: NotificationSettingsCard(alerts: alerts)),
      ),
    );
    expect(find.text('Budget alerts'), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(find.byKey(const ValueKey('reminder-time')))
          .enabled,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey('daily-reminder')));
    await tester.pumpAndSettle();
    expect(alerts.dailyReminder, isTrue);
    expect(notifier.scheduled, contains(AlertCenter.reminderId));
    expect(find.text('9:00 PM'), findsOneWidget);
  });
}
