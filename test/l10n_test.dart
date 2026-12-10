import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intelligent_financial_copilot/l10n/l10n.dart';
import 'package:intelligent_financial_copilot/l10n/strings_ar.dart';
import 'package:intelligent_financial_copilot/l10n/strings_es.dart';
import 'package:intelligent_financial_copilot/l10n/strings_ur.dart';

/// Every English string passed to `context.tr(...)` or marked with `tx(...)`
/// in lib/, with adjacent string literals joined ('a' 'b' → 'ab').
Set<String> englishStrings() {
  final call = RegExp(r"\b(?:tr|tx)\(\s*((?:'(?:[^'\\]|\\.)*'\s*)+)");
  final literal = RegExp(r"'((?:[^'\\]|\\.)*)'");
  final keys = <String>{};
  for (final file in Directory('lib').listSync(recursive: true)) {
    if (file is! File || !file.path.endsWith('.dart')) continue;
    if (file.path.contains(
      '${Platform.pathSeparator}l10n${Platform.pathSeparator}strings_',
    )) {
      continue;
    }
    for (final match in call.allMatches(file.readAsStringSync())) {
      final text = literal
          .allMatches(match.group(1)!)
          .map((m) => m.group(1)!)
          .join()
          .replaceAll(r'\n', '\n')
          .replaceAll(r"\'", "'");
      keys.add(text);
    }
  }
  return keys;
}

void main() {
  final keys = englishStrings();

  test('finds the app strings', () {
    expect(keys.length, greaterThan(250));
    expect(keys, contains('Dashboard'));
  });

  for (final (name, table) in [
    ('Arabic', stringsAr),
    ('Urdu', stringsUr),
    ('Spanish', stringsEs),
  ]) {
    test('$name translates every string', () {
      final missing = keys.where((k) => !table.containsKey(k)).toList()..sort();
      expect(missing, isEmpty, reason: 'Missing $name: ${missing.join(' | ')}');
    });

    test('$name keeps every {placeholder}', () {
      final placeholder = RegExp(r'\{\w+\}');
      for (final key in keys) {
        final want = placeholder.allMatches(key).map((m) => m[0]).toSet();
        final got = placeholder
            .allMatches(table[key] ?? key)
            .map((m) => m[0])
            .toSet();
        expect(got, want, reason: '$name: "$key"');
      }
    });
  }

  test('translate fills placeholders and falls back to English', () {
    expect(
      translate('{n} days left this month', 'en', {'n': 3}),
      '3 days left this month',
    );
    expect(translate('Not a real key', 'ar'), 'Not a real key');
    expect(translate('Dashboard', 'es'), stringsEs['Dashboard']);
  });
}
