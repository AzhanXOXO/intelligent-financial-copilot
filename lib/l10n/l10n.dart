import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'strings_ar.dart';
import 'strings_es.dart';
import 'strings_ur.dart';

/// Languages the app ships in. English is the source language: every
/// translatable string in the code is written in English and looked up in the
/// other language tables at runtime, falling back to English when missing.
enum AppLanguage {
  en('en', 'English', 'English'),
  ar('ar', 'العربية', 'Arabic'),
  ur('ur', 'اردو', 'Urdu'),
  es('es', 'Español', 'Spanish');

  const AppLanguage(this.code, this.nativeName, this.englishName);
  final String code;

  /// The language's name written in that language, so people can always find
  /// their own language in the list whatever the app is currently showing.
  final String nativeName;
  final String englishName;

  Locale get locale => Locale(code);
  bool get isRtl => this == ar || this == ur;

  static List<Locale> get locales => [for (final l in values) l.locale];

  static AppLanguage fromCode(String? code) =>
      values.firstWhere((l) => l.code == code, orElse: () => AppLanguage.en);
}

const Map<String, Map<String, String>> _tables = {
  'ar': stringsAr,
  'ur': stringsUr,
  'es': stringsEs,
};

/// Translates [english] into [languageCode], filling `{name}` placeholders.
String translate(
  String english,
  String languageCode, [
  Map<String, Object?> args = const {},
]) {
  var text = _tables[languageCode]?[english] ?? english;
  args.forEach((key, value) => text = text.replaceAll('{$key}', '$value'));
  return text;
}

/// Text that reaches the screen from the database or the PHP API (category
/// names and error messages). Listed here so each one has a translation;
/// screens pass them through `context.tr` when showing them.
final serverTexts = [
  // Categories (schema.sql).
  tx('Food'), tx('Transport'), tx('Shopping'), tx('Bills'),
  tx('Entertainment'), tx('Health'), tx('Education'), tx('Travel'),
  tx('Other'), tx('Salary'), tx('Freelance'), tx('Business'), tx('Gift'),
  tx('Other Income'),
  // Older category names the app still knows (colours and icons too).
  tx('Housing'), tx('Food & dining'), tx('Investment'), tx('Other income'),
  // API messages a user can see.
  tx('Invalid email or password'), tx('Invalid email'),
  tx('Password must contain 8 to 72 bytes'), tx('Email already registered'),
  tx('Please log in'), tx('Your session expired. Please log in again.'),
  tx('The server could not complete the request.'),
  tx('Transaction not found'), tx('Choose a supported currency'),
  tx('Category must match transaction type'), tx('Request failed'),
  tx('The server returned an invalid response. Check the API address.'),
  tx('The server returned an invalid response.'),
  tx('The server took too long. Check Wi-Fi and try again.'),
  tx(
    'Cannot reach the server. Connect to the same Wi-Fi as your laptop and check XAMPP.',
  ),
  tx('Please wait for the current save.'),
  tx('Unable to load your finances. Please retry.'),
  tx('Choose a valid category. Refresh and try again.'),
  // Assistant messages (assistant/index.php, helpers/assistant.php).
  tx('The assistant is not set up on the server yet.'),
  tx(
    'The server could not reach the AI service. Check the laptop’s internet connection.',
  ),
  tx('The assistant is busy right now. Try again in a minute.'),
  tx('The assistant is not set up correctly on the server.'),
  tx('The assistant could not answer right now.'),
  tx('The assistant could not answer that. Try asking in a different way.'),
  tx('Invalid history'),
  // Google sign-in (auth/google.php, auth/login.php, google_auth.dart).
  tx('Google sign-in is not set up on the server yet.'),
  tx('Google sign-in failed. Please try again.'),
  tx('Your Google account email is not verified.'),
  tx('This email is linked to a different Google account.'),
  tx(
    'The server could not reach Google. Check the laptop’s internet connection.',
  ),
  tx('This account uses Google sign-in. Tap Continue with Google.'),
  tx('Google sign-in is not set up correctly for this app.'),
  tx('Restart the app to use the new Google setup.'),
  // Email verification (auth/verify_email.php, auth/resend_code.php).
  tx('That code is not correct.'),
  tx('This email is already verified. Please log in.'),
  tx('This code has expired. Tap Resend code.'),
  tx('Too many wrong codes. Tap Resend code for a new one.'),
  tx('Please wait a minute before asking for another code.'),
  tx('Too many codes were requested. Try again in an hour.'),
  tx('The verification email could not be sent. Please try again.'),
  // Voice entry (assistant/parse.php, core/services/voice_input.dart).
  tx(
    'That did not sound like a transaction. Try something like “I spent 500 on food today”.',
  ),
  tx(
    'Allow microphone access and make sure speech recognition is available on this phone.',
  ),
  // Currency names and countries (models/account_currency.dart).
  tx('Pakistani Rupee'), tx('Pakistan'), tx('US Dollar'),
  tx('United States'), tx('British Pound'), tx('United Kingdom'),
  tx('Euro'), tx('European Union / Eurozone'), tx('UAE Dirham'),
  tx('United Arab Emirates'), tx('Saudi Riyal'), tx('Saudi Arabia'),
  tx('Qatari Riyal'), tx('Qatar'), tx('Kuwaiti Dinar'), tx('Kuwait'),
  tx('Canadian Dollar'), tx('Canada'), tx('Australian Dollar'),
  tx('Australia'), tx('Indian Rupee'), tx('India'), tx('Chinese Yuan'),
  tx('China'), tx('Japanese Yen'), tx('Japan'), tx('Turkish Lira'),
  tx('Turkey'),
];

/// Marks an English string that is translated later, where it is shown
/// (for text kept in lists or models outside a widget's build).
String tx(String english) => english;

extension Translate on BuildContext {
  AppLanguage get language =>
      AppLanguage.fromCode(Localizations.maybeLocaleOf(this)?.languageCode);

  /// The current language's version of an English UI string.
  String tr(String english, [Map<String, Object?> args = const {}]) =>
      translate(english, language.code, args);

  /// Letter spacing that is safe for the current script. Arabic and Urdu
  /// letters join, so any extra spacing breaks the words apart.
  double spacing(double latin) => language.isRtl ? 0 : latin;

  /// "Oct 15, 2026" in the current language.
  String shortDate(DateTime date) => DateFormat.yMMMd(_dateLocale).format(date);

  /// "December 2026" in the current language.
  String monthLabel(DateTime date) =>
      DateFormat.yMMMM(_dateLocale).format(date);

  /// The current language, with the date names for all four languages loaded
  /// (they ship inside the intl package, so loading is immediate).
  String get _dateLocale => _dateNamesLoaded ? language.code : 'en';

  /// "Dec 24" (no year) in the current language.
  String dayMonth(DateTime date) => DateFormat.MMMd(_dateLocale).format(date);
}

// Loads the bundled date names once; the data is local, so it is ready
// as soon as this runs.
final bool _dateNamesLoaded = () {
  initializeDateFormatting();
  return true;
}();
