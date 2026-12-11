import 'package:flutter/material.dart';

import '../../core/api/server_address.dart';
import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../settings/server_settings_dialog.dart';
import '../../shared/widgets/finance_widgets.dart';
import '../../shared/widgets/motion.dart';
import '../../state/finance_store.dart';
import '../../models/account_currency.dart';
import '../../l10n/l10n.dart';
import '../../l10n/language_scope.dart';
import '../../core/services/notifications.dart';
import 'currency_picker.dart';
import 'notification_settings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.themeMode,
  });
  final FinanceStore store;
  final ValueNotifier<ThemeMode> themeMode;
  Future<void> _changeCurrency(BuildContext context) async {
    if (store.saving) return;
    final selected = await showCopilotDialog<AccountCurrency>(
      context: context,
      builder: (_) => CurrencyPicker(selected: store.currency),
    );
    if (selected == null ||
        selected.code == store.currency.code ||
        !context.mounted) {
      return;
    }
    final confirmed = await showCopilotDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.tr('Change account currency to {code}?', {
            'code': selected.code,
          }),
        ),
        content: Text(
          context.tr(
            'Existing transaction and budget values will stay the same. They will be displayed in the selected currency, without automatic exchange-rate conversion.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel')),
          ),
          FilledButton(
            key: const ValueKey('confirm-currency'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Change currency')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await store.updateCurrency(selected);
      if (context.mounted) {
        showAppMessage(
          context,
          context.tr(
            'Account currency changed to {code}. Values were not converted.',
            {'code': store.currency.code},
          ),
        );
      }
    } catch (e) {
      if (context.mounted) showAppMessage(context, e.toString());
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showCopilotDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.logout_rounded, color: context.accent),
        title: Text(context.tr('Log out?')),
        content: Text(
          context.tr(
            'Your finances stay saved. Sign in again whenever you need them.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Stay')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Log out')),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      try {
        await store.logout();
      } catch (e) {
        if (context.mounted) showAppMessage(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) => PageContent(
    children: [
      Eyebrow(context.tr('Make it yours')),
      const SizedBox(height: 8),
      Text(context.tr('Your profile'), style: context.type.headlineMedium),
      const SizedBox(height: 8),
      Text(context.tr('A space for you and your preferences.')),
      const SizedBox(height: 24),
      Reveal(
        child: HeroCard(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.mint.withValues(alpha: .35),
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: const Color(0xFFEEE7FF),
                    child: Text(
                      store.fullName.isEmpty
                          ? '?'
                          : store.fullName.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 30,
                        color: Color(0xFF6250B2),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  store.fullName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: context.spacing(-.6),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  store.email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFE2DAFF),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    context.tr('PERSONAL ACCOUNT'),
                    style: TextStyle(
                      color: const Color(0xFFEEE7FF),
                      fontSize: 12,
                      letterSpacing: context.spacing(1.6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      SectionHeading(context.tr('Preferences')),
      Reveal(
        delay: 100,
        child: SurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeMode,
                builder: (_, mode, _) => SwitchListTile(
                  secondary: AnimatedSwitcher(
                    duration: Motion.duration(context, Motion.standard),
                    child: Icon(
                      context.isDark
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      key: ValueKey(context.isDark),
                      color: context.accent,
                    ),
                  ),
                  title: Text(context.tr('Dark mode')),
                  subtitle: Text(
                    context.isDark
                        ? context.tr('A little easier on the eyes')
                        : context.tr('A fresh, lighter perspective'),
                    style: context.type.bodySmall,
                  ),
                  value: mode == ThemeMode.dark,
                  onChanged: (dark) =>
                      themeMode.value = dark ? ThemeMode.dark : ThemeMode.light,
                ),
              ),
              const Divider(height: 1, indent: 58, endIndent: 16),
              ListTile(
                key: const ValueKey('language-setting'),
                leading: Icon(Icons.translate_rounded, color: context.accent),
                title: Text(context.tr('Language')),
                subtitle: Text(
                  LanguageScope.of(context).value.nativeName,
                  style: context.type.bodySmall,
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => showLanguagePicker(context),
              ),
              const Divider(height: 1, indent: 58, endIndent: 16),
              ListTile(
                key: const ValueKey('currency-setting'),
                leading: Icon(Icons.payments_outlined, color: context.accent),
                title: Text(context.tr('Currency')),
                subtitle: Text(
                  '${context.tr(store.currency.name)} (${store.currency.code})',
                  style: context.type.bodySmall,
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: store.saving ? null : () => _changeCurrency(context),
              ),
              const Divider(height: 1, indent: 58, endIndent: 16),
              ListTile(
                key: const ValueKey('server-setting'),
                leading: Icon(Icons.dns_outlined, color: context.accent),
                title: Text(context.tr('Server address')),
                subtitle: Text(
                  context.ltr(serverLabel(store.serverAddress)),
                  style: context.type.bodySmall,
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: store.saving
                    ? null
                    : () => showServerSettings(context, store),
              ),
            ],
          ),
        ),
      ),
      if (AlertScope.maybeOf(context) case final alerts?) ...[
        SectionHeading(context.tr('Notifications')),
        Reveal(delay: 140, child: NotificationSettingsCard(alerts: alerts)),
      ],
      SectionHeading(context.tr('About your copilot')),
      Reveal(
        delay: 180,
        child: SurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const BrandMark(size: 28),
                title: Text(context.tr('About Copilot')),
                subtitle: Text(
                  context.tr('Version 1.0.0 · Financial Copilot'),
                  style: context.type.bodySmall,
                ),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () => showCopilotDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(context.tr('Intelligent Financial Copilot')),
                    icon: const Center(child: BrandMark(size: 48)),
                    content: Text(
                      context.tr(
                        'Version 1.0.0\n\nTrack income, expenses, and monthly budgets in your personal account. Built with Flutter, PHP, and MariaDB.',
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          showLicensePage(
                            context: context,
                            applicationName: 'Intelligent Financial Copilot',
                          );
                        },
                        child: Text(context.tr('Licenses')),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(context.tr('Got it')),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, indent: 58, endIndent: 16),
              ExpansionTile(
                leading: Icon(Icons.layers_outlined, color: context.accent),
                title: Text(context.tr('Your financial workspace')),
                subtitle: Text(
                  context.tr('How your finances are saved'),
                  style: context.type.bodySmall,
                ),
                shape: const Border(),
                collapsedShape: const Border(),
                childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  Text(
                    context.tr(
                      'Transactions and budgets are saved to your account and stay available after restarting or logging out. Your theme and language are remembered on this phone.',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),
      PressDepth(
        child: OutlinedButton.icon(
          onPressed: () => _logout(context),
          icon: const Icon(Icons.logout, size: 18),
          label: Text(context.tr('Log out')),
        ),
      ),
      const SizedBox(height: 24),
      Center(
        child: Text(
          context.tr('CLARITY FOR YOUR EVERYDAY.'),
          style: TextStyle(
            fontSize: 12,
            color: context.muted,
            letterSpacing: context.spacing(1.6),
          ),
        ),
      ),
    ],
  );
}
