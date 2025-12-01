import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for managing app language/locale
class LanguageProvider extends ChangeNotifier {
  Locale _currentLocale = const Locale('en', 'US');
  static const String _languagePreferenceKey = 'selected_language';

  // 🌐 Supported locales - matches AppLocalizations.supportedLocales
  static const List<Locale> supportedLocales = [
    Locale('en', 'US'), // English
    Locale('es', 'ES'), // Spanish
    Locale('fr', 'FR'), // French
    Locale('de', 'DE'), // German
    Locale('zh', 'CN'), // Chinese
    Locale('ja', 'JP'), // Japanese
    Locale('pt', 'BR'), // Portuguese
    Locale('ar', 'SA'), // Arabic
  ];

  Locale get currentLocale => _currentLocale;

  String get currentLanguageCode => _currentLocale.languageCode;

  String get currentLanguageName {
    switch (_currentLocale.languageCode) {
      case 'en':
        return 'English';
      case 'es':
        return 'Español';
      case 'fr':
        return 'Français';
      case 'de':
        return 'Deutsch';
      case 'zh':
        return '中文';
      case 'ja':
        return '日本語';
      case 'pt':
        return 'Português';
      case 'ar':
        return 'العربية';
      default:
        return 'English';
    }
  }

  /// Initialize language from saved preferences
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLanguage = prefs.getString(_languagePreferenceKey);

      if (savedLanguage != null) {
        final parts = savedLanguage.split('_');
        if (parts.length == 2) {
          _currentLocale = Locale(parts[0], parts[1]);
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error loading saved language: $e');
    }
  }

  /// 🎯 ONE-SHOT METHOD: Change the app language and force global rebuild
  /// This method updates the locale, saves it to persistent storage,
  /// and triggers a rebuild of all screens listening to this provider.
  ///
  /// Usage: `await context.read<LanguageProvider>().changeLanguage(newLocale);`
  Future<void> changeLanguage(Locale newLocale) async {
    if (_currentLocale == newLocale) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _languagePreferenceKey,
        '${newLocale.languageCode}_${newLocale.countryCode}',
      );

      _currentLocale = newLocale;

      // 🔥 FORCE GLOBAL REBUILD - This notifies ALL screens listening to this provider
      // MaterialApp in app.dart uses Consumer2 which automatically rebuilds when this is called
      notifyListeners();

      debugPrint(
          '✅ Language changed to: ${newLocale.languageCode}_${newLocale.countryCode}');
    } catch (e) {
      debugPrint('❌ Error saving language preference: $e');
      rethrow;
    }
  }

  /// Get list of available languages with their details
  List<LanguageOption> get availableLanguages => [
        LanguageOption(
          locale: const Locale('en', 'US'),
          name: 'English',
          nativeName: 'English',
          flag: '🇺🇸',
        ),
        LanguageOption(
          locale: const Locale('es', 'ES'),
          name: 'Spanish',
          nativeName: 'Español',
          flag: '🇪🇸',
        ),
        LanguageOption(
          locale: const Locale('fr', 'FR'),
          name: 'French',
          nativeName: 'Français',
          flag: '🇫🇷',
        ),
        LanguageOption(
          locale: const Locale('de', 'DE'),
          name: 'German',
          nativeName: 'Deutsch',
          flag: '🇩🇪',
        ),
        LanguageOption(
          locale: const Locale('zh', 'CN'),
          name: 'Chinese',
          nativeName: '中文',
          flag: '🇨🇳',
        ),
        LanguageOption(
          locale: const Locale('ja', 'JP'),
          name: 'Japanese',
          nativeName: '日本語',
          flag: '🇯🇵',
        ),
        LanguageOption(
          locale: const Locale('pt', 'BR'),
          name: 'Portuguese',
          nativeName: 'Português',
          flag: '🇧🇷',
        ),
        LanguageOption(
          locale: const Locale('ar', 'SA'),
          name: 'Arabic',
          nativeName: 'العربية',
          flag: '🇸🇦',
        ),
      ];

  /// Check if current language is RTL (Right-to-Left)
  bool get isRTL => _currentLocale.languageCode == 'ar';
}

/// Model for language options
class LanguageOption {
  final Locale locale;
  final String name;
  final String nativeName;
  final String flag;

  LanguageOption({
    required this.locale,
    required this.name,
    required this.nativeName,
    required this.flag,
  });
}
