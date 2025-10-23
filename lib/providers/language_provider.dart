import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for managing app language/locale
class LanguageProvider extends ChangeNotifier {
  Locale _currentLocale = const Locale('en', 'US');
  static const String _languagePreferenceKey = 'selected_language';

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

  /// Change the app language
  Future<void> changeLanguage(Locale newLocale) async {
    if (_currentLocale == newLocale) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _languagePreferenceKey,
        '${newLocale.languageCode}_${newLocale.countryCode}',
      );

      _currentLocale = newLocale;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving language preference: $e');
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
