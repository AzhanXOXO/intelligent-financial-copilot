import 'package:flutter/material.dart';

import '../../core/services/notifications.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/finance_widgets.dart';

/// Profile → Notifications: budget alerts and the daily reminder.
class NotificationSettingsCard extends StatelessWidget {
  const NotificationSettingsCard({super.key, required this.alerts});
  final AlertCenter alerts;

  void _refused(BuildContext context) => showAppMessage(
    context,
    context.tr(
      'Notifications are turned off for this app. Allow them in the phone settings.',
    ),
  );

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: alerts.reminderTime,
      helpText: context.tr('Reminder time'),
    );
    if (picked == null || !context.mounted) return;
    if (!await alerts.setDailyReminder(true, time: picked) && context.mounted) {
      _refused(context);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: alerts,
    builder: (context, _) => SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            key: const ValueKey('budget-alerts'),
            secondary: Icon(
              Icons.notifications_active_outlined,
              color: context.accent,
            ),
            title: Text(context.tr('Budget alerts')),
            subtitle: Text(
              context.tr('When a budget reaches 80% and when it is used up'),
              style: context.type.bodySmall,
            ),
            value: alerts.budgetAlerts,
            onChanged: (on) async {
              if (!await alerts.setBudgetAlerts(on) && context.mounted) {
                _refused(context);
              }
            },
          ),
          const Divider(height: 1, indent: 58, endIndent: 16),
          SwitchListTile(
            key: const ValueKey('daily-reminder'),
            secondary: Icon(Icons.alarm_rounded, color: context.accent),
            title: Text(context.tr('Daily reminder')),
            subtitle: Text(
              context.tr('A nudge to record what you spent today'),
              style: context.type.bodySmall,
            ),
            value: alerts.dailyReminder,
            onChanged: (on) async {
              if (!await alerts.setDailyReminder(on) && context.mounted) {
                _refused(context);
              }
            },
          ),
          const Divider(height: 1, indent: 58, endIndent: 16),
          ListTile(
            key: const ValueKey('reminder-time'),
            enabled: alerts.dailyReminder,
            leading: Icon(Icons.schedule_rounded, color: context.accent),
            title: Text(context.tr('Reminder time')),
            subtitle: Text(
              alerts.reminderTime.format(context),
              style: context.type.bodySmall,
            ),
            trailing: const Icon(Icons.chevron_right_rounded, size: 18),
            onTap: () => _pickTime(context),
          ),
        ],
      ),
    ),
  );
}
