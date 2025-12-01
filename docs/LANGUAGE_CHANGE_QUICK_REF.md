# 🚀 Quick Reference: Language Change

## Change Language (One Line)

```dart
await context.read<LanguageProvider>().changeLanguage(const Locale('es', 'ES'));
```

## Use Localized Strings

```dart
final l10n = AppLocalizations.of(context);
Text(l10n?.welcomeMessage ?? 'Welcome')
```

## Supported Locales

```dart
const Locale('en', 'US') // English 🇺🇸
const Locale('es', 'ES') // Spanish 🇪🇸
const Locale('fr', 'FR') // French 🇫🇷
const Locale('de', 'DE') // German 🇩🇪
const Locale('zh', 'CN') // Chinese 🇨🇳
const Locale('ja', 'JP') // Japanese 🇯🇵
const Locale('pt', 'BR') // Portuguese 🇧🇷
const Locale('ar', 'SA') // Arabic 🇸🇦
```

## Get Current Language

```dart
final currentLocale = context.watch<LanguageProvider>().currentLocale;
final languageCode = context.watch<LanguageProvider>().currentLanguageCode;
final languageName = context.watch<LanguageProvider>().currentLanguageName;
```

## Full Example

```dart
class MyScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    
    return ElevatedButton(
      onPressed: () async {
        await context.read<LanguageProvider>().changeLanguage(
          const Locale('es', 'ES'),
        );
      },
      child: Text(l10n?.changeLanguage ?? 'Change Language'),
    );
  }
}
```

## That's It! 🎉

No app restart needed. All screens update instantly!
