import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';

class LanguageSelectionDialog extends StatefulWidget {
  const LanguageSelectionDialog({super.key});

  @override
  State<LanguageSelectionDialog> createState() =>
      _LanguageSelectionDialogState();
}

class _LanguageSelectionDialogState extends State<LanguageSelectionDialog> {
  bool _isLoading = false;
  String _selectedLanguage = 'en';
  String _currentLanguage = 'en';

  final List<LanguageOption> _languages = [
    LanguageOption(
      code: 'en',
      name: 'English',
      nativeName: 'English',
      flag: '🇺🇸',
    ),
    LanguageOption(
      code: 'es',
      name: 'Spanish',
      nativeName: 'Español',
      flag: '🇪🇸',
    ),
    LanguageOption(
      code: 'fr',
      name: 'French',
      nativeName: 'Français',
      flag: '🇫🇷',
    ),
    LanguageOption(
      code: 'de',
      name: 'German',
      nativeName: 'Deutsch',
      flag: '🇩🇪',
    ),
    LanguageOption(
      code: 'it',
      name: 'Italian',
      nativeName: 'Italiano',
      flag: '🇮🇹',
    ),
    LanguageOption(
      code: 'pt',
      name: 'Portuguese',
      nativeName: 'Português',
      flag: '🇵🇹',
    ),
    LanguageOption(
      code: 'ru',
      name: 'Russian',
      nativeName: 'Русский',
      flag: '🇷🇺',
    ),
    LanguageOption(
      code: 'zh',
      name: 'Chinese (Simplified)',
      nativeName: '中文 (简体)',
      flag: '🇨🇳',
    ),
    LanguageOption(
      code: 'ja',
      name: 'Japanese',
      nativeName: '日本語',
      flag: '🇯🇵',
    ),
    LanguageOption(
      code: 'ko',
      name: 'Korean',
      nativeName: '한국어',
      flag: '🇰🇷',
    ),
    LanguageOption(
      code: 'ar',
      name: 'Arabic',
      nativeName: 'العربية',
      flag: '🇸🇦',
    ),
    LanguageOption(
      code: 'hi',
      name: 'Hindi',
      nativeName: 'हिन्दी',
      flag: '🇮🇳',
    ),
    LanguageOption(
      code: 'nl',
      name: 'Dutch',
      nativeName: 'Nederlands',
      flag: '🇳🇱',
    ),
    LanguageOption(
      code: 'sv',
      name: 'Swedish',
      nativeName: 'Svenska',
      flag: '🇸🇪',
    ),
    LanguageOption(
      code: 'no',
      name: 'Norwegian',
      nativeName: 'Norsk',
      flag: '🇳🇴',
    ),
    LanguageOption(
      code: 'da',
      name: 'Danish',
      nativeName: 'Dansk',
      flag: '🇩🇰',
    ),
    LanguageOption(
      code: 'fi',
      name: 'Finnish',
      nativeName: 'Suomi',
      flag: '🇫🇮',
    ),
    LanguageOption(
      code: 'pl',
      name: 'Polish',
      nativeName: 'Polski',
      flag: '🇵🇱',
    ),
    LanguageOption(
      code: 'tr',
      name: 'Turkish',
      nativeName: 'Türkçe',
      flag: '🇹🇷',
    ),
    LanguageOption(
      code: 'th',
      name: 'Thai',
      nativeName: 'ไทย',
      flag: '🇹🇭',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentLanguage();
  }

  Future<void> _loadCurrentLanguage() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final currentLang = prefs.getString('selected_language') ?? 'en';

      setState(() {
        _currentLanguage = currentLang;
        _selectedLanguage = currentLang;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading current language: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveLanguage(String languageCode) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);

    try {
      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_language', languageCode);

      // Save to Firestore
      if (authProvider.user != null) {
        await FirebaseFirestore.instance
            .collection('user_preferences')
            .doc(authProvider.user!.id)
            .set({
          'language': languageCode,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      setState(() {
        _currentLanguage = languageCode;
        _isLoading = false;
      });

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content:
                Text('Language changed to ${_getLanguageName(languageCode)}'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving language: $e');
      setState(() => _isLoading = false);

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Error saving language: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  String _getLanguageName(String code) {
    final language = _languages.firstWhere(
      (lang) => lang.code == code,
      orElse: () => _languages.first,
    );
    return language.name;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Select Language',
          style: ResponsiveTypography.headline2(context)),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                itemCount: _languages.length,
                itemBuilder: (context, index) {
                  final language = _languages[index];
                  final isSelected = _selectedLanguage == language.code;
                  final isCurrent = _currentLanguage == language.code;

                  return ListTile(
                    leading: Text(
                      language.flag,
                      style: const TextStyle(fontSize: 24),
                    ),
                    title: Text(
                      language.name,
                      style: ResponsiveTypography.body1(context).copyWith(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isCurrent
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      language.nativeName,
                      style: ResponsiveTypography.body2(context).copyWith(
                        color: isCurrent
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                    trailing: isCurrent
                        ? Icon(
                            Icons.check_circle,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        : isSelected
                            ? const Icon(Icons.radio_button_checked)
                            : const Icon(Icons.radio_button_unchecked),
                    onTap: () {
                      setState(() {
                        _selectedLanguage = language.code;
                      });
                    },
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedLanguage != _currentLanguage && !_isLoading
              ? () async {
                  final navigator = Navigator.of(context);
                  await _saveLanguage(_selectedLanguage);
                  if (mounted) {
                    navigator.pop();
                  }
                }
              : null,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}

class LanguageOption {
  LanguageOption({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
  });
  final String code;
  final String name;
  final String nativeName;
  final String flag;
}
