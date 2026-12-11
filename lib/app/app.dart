import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/theme/app_theme.dart';
import '../core/currency_scope.dart';
import '../core/services/notifications.dart';
import '../features/assistant/assistant_screen.dart';
import '../features/auth/verify_email_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/transactions/add_transaction_screen.dart';
import '../state/finance_store.dart';
import '../models/finance_transaction.dart';
import '../l10n/l10n.dart';
import '../l10n/language_scope.dart';
import 'app_shell.dart';

class FinancialCopilotApp extends StatefulWidget {
  const FinancialCopilotApp({super.key, this.store, this.alerts});
  final FinanceStore? store;

  /// Budget alerts and the daily reminder. Created automatically for the
  /// real app; tests pass one with a fake notifier, or none.
  final AlertCenter? alerts;
  @override
  State<FinancialCopilotApp> createState() => _FinancialCopilotAppState();
}

class _FinancialCopilotAppState extends State<FinancialCopilotApp> {
  late final _store = widget.store ?? FinanceStore();
  late final AlertCenter? _alerts =
      widget.alerts ??
      (widget.store == null
          ? AlertCenter(
              notifier: LocalNotifier(),
              settings: SecureSettingsStore(),
              language: () => _language.value.code,
            )
          : null);
  final _navigator = GlobalKey<NavigatorState>();
  bool _wasAuthenticated = false;
  @override
  void initState() {
    super.initState();
    _store.addListener(_authChanged);
    final alerts = _alerts;
    if (alerts != null) {
      alerts.onOpen = _openFromNotification;
      _store.addListener(_checkBudgets);
      _language.addListener(_alertLanguageChanged);
      alerts.start().catchError((_) {});
    }
    // Remember the user's light/dark choice between launches. Skipped when a
    // store is injected (tests), where no platform storage is available.
    if (widget.store == null) {
      _restoreTheme();
      _restoreLanguage();
    }
  }

  static const _themeKey = 'theme_mode';
  static const _languageKey = 'app_language';
  static const _settings = FlutterSecureStorage();

  Future<void> _restoreTheme() async {
    try {
      final saved = await _settings.read(key: _themeKey);
      if (saved == 'dark' && mounted) _theme.value = ThemeMode.dark;
    } catch (_) {
      // Keep the default theme if storage is unavailable.
    }
    if (mounted) _theme.addListener(_saveTheme);
  }

  Future<void> _restoreLanguage() async {
    try {
      final saved = await _settings.read(key: _languageKey);
      if (saved != null && mounted) {
        _language.value = AppLanguage.fromCode(saved);
      }
    } catch (_) {
      // Keep the default language if storage is unavailable.
    }
    if (mounted) _language.addListener(_saveLanguage);
  }

  void _saveLanguage() {
    _settings
        .write(key: _languageKey, value: _language.value.code)
        .catchError((_) {});
  }

  void _saveTheme() {
    _settings
        .write(
          key: _themeKey,
          value: _theme.value == ThemeMode.dark ? 'dark' : 'light',
        )
        .catchError((_) {});
  }

  void _checkBudgets() {
    // Runs after each load or save has finished.
    if (!_store.loading && !_store.saving) {
      _alerts?.checkBudgets(_store).catchError((_) {});
    }
  }

  void _alertLanguageChanged() => _alerts?.languageChanged().catchError((_) {});

  void _openFromNotification(String? payload) {
    if (payload != AlertCenter.addPayload) return;
    // Wait for the sign-in check at start-up before opening the form.
    Future<void> open([int tries = 0]) async {
      if (!mounted) return;
      if (_store.authenticated && _navigator.currentState != null) {
        _navigator.currentState!.pushNamed('/add-transaction');
      } else if (tries < 20) {
        await Future.delayed(const Duration(milliseconds: 500));
        await open(tries + 1);
      }
    }

    open();
  }

  void _authChanged() {
    if (_wasAuthenticated && !_store.authenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _navigator.currentState?.pushNamedAndRemoveUntil(
            '/login',
            (_) => false,
          );
        }
      });
    }
    _wasAuthenticated = _store.authenticated;
  }

  final _theme = ValueNotifier(ThemeMode.light);
  final _language = ValueNotifier(AppLanguage.en);
  @override
  void dispose() {
    _store.removeListener(_authChanged);
    _store.removeListener(_checkBudgets);
    _language.removeListener(_alertLanguageChanged);
    if (widget.alerts == null) _alerts?.dispose();
    _theme.removeListener(_saveTheme);
    if (widget.store == null) _store.dispose();
    _theme.dispose();
    _language.removeListener(_saveLanguage);
    _language.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_theme, _language]),
    builder: (_, _) => MaterialApp(
      navigatorKey: _navigator,
      builder: (context, child) => ListenableBuilder(
        listenable: _store,
        builder: (_, _) {
          Widget scoped = LanguageScope(
            language: _language,
            child: CurrencyScope(currency: _store.currency, child: child!),
          );
          final alerts = _alerts;
          if (alerts != null) {
            scoped = AlertScope(alerts: alerts, child: scoped);
          }
          return scoped;
        },
      ),
      title: 'Intelligent Financial Copilot',
      locale: _language.value.locale,
      supportedLocales: AppLanguage.locales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightFor(joinedScript: _language.value.isRtl),
      darkTheme: AppTheme.darkFor(joinedScript: _language.value.isRtl),
      themeMode: _theme.value,
      themeAnimationDuration:
          MediaQuery.maybeOf(context)?.disableAnimations == true
          ? Duration.zero
          : const Duration(milliseconds: 350),
      initialRoute: '/',
      routes: {
        '/': (_) => SplashScreen(store: _store),
        '/login': (_) => LoginScreen(store: _store),
        '/signup': (_) => SignupScreen(store: _store),
        '/home': (_) => _store.authenticated
            ? AppShell(store: _store, themeMode: _theme)
            : LoginScreen(store: _store),
        '/add-transaction': (context) => AddTransactionScreen(
          store: _store,
          transaction:
              ModalRoute.of(context)?.settings.arguments as FinanceTransaction?,
        ),
        '/assistant': (_) => AssistantScreen(store: _store),
        '/verify-email': (context) => VerifyEmailScreen(
          store: _store,
          email: ModalRoute.of(context)?.settings.arguments as String? ?? '',
        ),
      },
    ),
  );
}
