import 'package:flutter/material.dart';

import 'l10n.dart';

/// Gives any screen access to the user's chosen language so it can change it
/// (Profile → Language, or the language button on the sign-in screens).
class LanguageScope extends InheritedNotifier<ValueNotifier<AppLanguage>> {
  const LanguageScope({
    super.key,
    required ValueNotifier<AppLanguage> language,
    required super.child,
  }) : super(notifier: language);

  static ValueNotifier<AppLanguage> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()!.notifier!;
}

/// Lets the user pick one of the four languages. Each option shows the
/// language's own name plus its English name, and the current one is marked.
Future<void> showLanguagePicker(BuildContext context) async {
  final language = LanguageScope.of(context);
  final picked = await showModalBottomSheet<AppLanguage>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              context.tr('Language'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final option in AppLanguage.values)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(option.nativeName),
              // The English name helps when the current language is unfamiliar.
              subtitle: option.nativeName == option.englishName
                  ? null
                  : Text(option.englishName),
              trailing: option == language.value
                  ? Icon(
                      Icons.check_circle_rounded,
                      color: Theme.of(context).colorScheme.primary,
                      semanticLabel: context.tr('Selected'),
                    )
                  : null,
              selected: option == language.value,
              onTap: () => Navigator.pop(context, option),
            ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
  if (picked != null) language.value = picked;
}

/// Small "🌐 English" button for the sign-in screens, so a user can switch
/// language before they have an account.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => showLanguagePicker(context),
    icon: const Icon(Icons.translate_rounded, size: 18),
    label: Text(LanguageScope.of(context).value.nativeName),
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
  );
}
