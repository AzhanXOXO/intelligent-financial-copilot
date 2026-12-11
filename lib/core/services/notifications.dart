import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/l10n.dart';
import '../../models/finance_transaction.dart';
import '../../state/finance_store.dart';
import '../formatters.dart';

/// What the app needs from the phone's notification system (tests use a fake).
abstract class Notifier {
  Future<void> init({required void Function(String? payload) onTap});
  Future<bool> requestPermission();
  Future<void> show(int id, String title, String body, {String? payload});
  Future<void> scheduleDaily(
    int id,
    TimeOfDay time,
    String title,
    String body, {
    String? payload,
  });
  Future<void> cancel(int id);

  /// The payload of the notification that opened the app, if any.
  Future<String?> launchPayload();
}

/// Android notifications through flutter_local_notifications.
class LocalNotifier implements Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _timeZoneReady = false;

  static const _alerts = AndroidNotificationDetails(
    'budget_alerts',
    'Budget alerts',
    channelDescription: 'When spending reaches 80% or 100% of a budget',
    importance: Importance.high,
    priority: Priority.high,
    icon: 'ic_stat_copilot',
    color: Color(0xFF6C5CE7),
  );
  static const _reminders = AndroidNotificationDetails(
    'daily_reminder',
    'Daily reminder',
    channelDescription: 'A daily reminder to record what you spent',
    icon: 'ic_stat_copilot',
    color: Color(0xFF6C5CE7),
  );

  @override
  Future<void> init({required void Function(String? payload) onTap}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_copilot'),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ??
      await _android?.areNotificationsEnabled() ??
      false;

  @override
  Future<void> show(int id, String title, String body, {String? payload}) =>
      _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: const NotificationDetails(android: _alerts),
      );

  @override
  Future<void> scheduleDaily(
    int id,
    TimeOfDay time,
    String title,
    String body, {
    String? payload,
  }) async {
    if (!_timeZoneReady) {
      tz_data.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        // Unknown zone name: keep UTC rather than failing.
      }
      _timeZoneReady = true;
    }
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      payload: payload,
      scheduledDate: next,
      notificationDetails: const NotificationDetails(android: _reminders),
      // Inexact is fine for a reminder and needs no exact-alarm permission.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    return details?.didNotificationLaunchApp == true
        ? details!.notificationResponse?.payload
        : null;
  }
}

/// Where alert settings are kept (tests use memory).
abstract class SettingsStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SecureSettingsStore implements SettingsStore {
  static const _storage = FlutterSecureStorage();
  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
}

/// Budget alerts and the daily reminder. Alerts are worked out on the phone
/// from the same figures the dashboard shows; nothing extra goes to a server.
class AlertCenter extends ChangeNotifier {
  AlertCenter({
    required this.notifier,
    required this.settings,
    required this.language,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Notifier notifier;
  final SettingsStore settings;

  /// The app language code, read when a notification is written.
  final String Function() language;
  final DateTime Function() _clock;

  static const _key = 'alert_settings';
  static const reminderId = 1;
  static const addPayload = 'add-transaction';

  bool budgetAlerts = true;
  bool dailyReminder = false;
  TimeOfDay reminderTime = const TimeOfDay(hour: 21, minute: 0);

  /// Alerts already shown this month, e.g. "2026-12|Food|80".
  final Set<String> _sent = {};
  bool _loaded = false;

  /// Called when a notification is tapped (or opened the app).
  void Function(String? payload)? onOpen;

  String _t(String english, [Map<String, Object?> args = const {}]) =>
      translate(english, language(), args);

  Future<void> start() async {
    await notifier.init(onTap: (payload) => onOpen?.call(payload));
    try {
      final raw = await settings.read(_key);
      if (raw != null) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        budgetAlerts = json['budget'] as bool? ?? true;
        dailyReminder = json['daily'] as bool? ?? false;
        reminderTime = TimeOfDay(
          hour: json['hour'] as int? ?? 21,
          minute: json['minute'] as int? ?? 0,
        );
        _sent.addAll((json['sent'] as List? ?? []).cast<String>());
      }
    } catch (_) {
      // Keep the defaults if storage is unavailable or the value is broken.
    }
    _loaded = true;
    notifyListeners();
    final payload = await notifier.launchPayload();
    if (payload != null) onOpen?.call(payload);
  }

  Future<void> _save() async {
    // Keep only this month's keys so the list never grows.
    final month = _monthKey(_clock());
    _sent.removeWhere((k) => !k.startsWith(month));
    try {
      await settings.write(
        _key,
        jsonEncode({
          'budget': budgetAlerts,
          'daily': dailyReminder,
          'hour': reminderTime.hour,
          'minute': reminderTime.minute,
          'sent': _sent.toList(),
        }),
      );
    } catch (_) {}
  }

  /// Turns budget alerts on or off. Returns false if Android refused the
  /// notification permission.
  Future<bool> setBudgetAlerts(bool on) async {
    if (on && !await notifier.requestPermission()) return false;
    budgetAlerts = on;
    notifyListeners();
    await _save();
    return true;
  }

  Future<bool> setDailyReminder(bool on, {TimeOfDay? time}) async {
    if (on && !await notifier.requestPermission()) return false;
    dailyReminder = on;
    if (time != null) reminderTime = time;
    notifyListeners();
    await _scheduleReminder();
    await _save();
    return true;
  }

  /// Rewrites the reminder (for example after the language changed).
  Future<void> _scheduleReminder() async {
    await notifier.cancel(reminderId);
    if (!dailyReminder) return;
    await notifier.scheduleDaily(
      reminderId,
      reminderTime,
      _t(tx('Did you spend anything today?')),
      _t(tx('Tap to add it now. A few seconds keeps your budget accurate.')),
      payload: addPayload,
    );
  }

  Future<void> languageChanged() => _scheduleReminder();

  static String _monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  /// Shows an alert the first time this month a budget passes 80% or 100%.
  /// Uses only the current month, whatever month the user is looking at.
  Future<void> checkBudgets(FinanceStore store) async {
    if (!_loaded || !budgetAlerts || !store.authenticated) return;
    final now = _clock();
    if (store.period.year != now.year || store.period.month != now.month) {
      return;
    }
    final month = _monthKey(now);
    final spent = <String, int>{};
    for (final t in store.transactions) {
      if (t.type == TransactionType.expense &&
          t.date.year == now.year &&
          t.date.month == now.month) {
        spent[t.category] = (spent[t.category] ?? 0) + t.amountCents;
      }
    }
    final checks = <(String key, String name, int spent, int limit)>[
      for (final entry in store.budgets.entries)
        if (entry.value > 0)
          (entry.key, _t(entry.key), spent[entry.key] ?? 0, entry.value),
      if (store.budget > 0)
        ('*', _t(tx('Monthly budget')), store.expenses, store.budget),
    ];
    var changed = false;
    for (final (key, name, used, limit) in checks) {
      final level = used >= limit
          ? 100
          : used * 100 >= limit * 80
          ? 80
          : 0;
      if (level == 0) continue;
      final id = '$month|$key|$level';
      // An "over budget" alert makes the 80% one pointless.
      if (_sent.contains(id) ||
          (level == 80 && _sent.contains('$month|$key|100'))) {
        continue;
      }
      _sent.add(id);
      changed = true;
      final amounts = {
        'category': name,
        'spent': money(used, currency: store.currency),
        'limit': money(limit, currency: store.currency),
        'percent': (used * 100 ~/ limit).toString(),
      };
      await notifier.show(
        // A stable id per budget, so a 100% alert replaces the 80% one.
        key.hashCode & 0x7ffffff,
        level == 100
            ? _t(tx('Over budget: {category}'), amounts)
            : _t(tx('{percent}% of {category} budget used'), amounts),
        level == 100
            ? _t(
                tx('You have spent {spent} of your {limit} limit this month.'),
                amounts,
              )
            : _t(
                tx(
                  '{spent} of {limit} spent. Slow down to stay within budget.',
                ),
                amounts,
              ),
        payload: 'budget',
      );
    }
    if (changed) await _save();
  }
}

/// Gives the Profile screen access to the alert settings.
class AlertScope extends InheritedNotifier<AlertCenter> {
  const AlertScope({
    super.key,
    required AlertCenter alerts,
    required super.child,
  }) : super(notifier: alerts);

  static AlertCenter? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AlertScope>()?.notifier;
}
