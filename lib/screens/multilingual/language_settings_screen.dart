// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/multilingual_service.dart';
import '../../core/services/service_registry.dart';
import '../../models/multilingual.dart';
import '../../widgets/animations/animated_card.dart';
import '../../providers/language_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({super.key});

  @override
  State<LanguageSettingsScreen> createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  late MultilingualService _multilingualService;
  List<SupportedLanguage> _supportedLanguages = [];
  String _currentLanguage = 'en';
  LanguageLearningSettings _learningSettings =
      LanguageLearningSettings.defaultSettings();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    debugPrint('🌐 LanguageSettingsScreen: initState called');
    try {
      // Get service from ServiceRegistry instead of Provider
      _multilingualService = ServiceRegistry().get<MultilingualService>();
      debugPrint('🌐 LanguageSettingsScreen: MultilingualService obtained');
      _loadData();
    } catch (e, stackTrace) {
      debugPrint('❌ LanguageSettingsScreen: Error in initState: $e');
      debugPrint('❌ Stack trace: $stackTrace');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadData() async {
    debugPrint('🌐 LanguageSettingsScreen: _loadData called');
    try {
      // Ensure service is initialized before accessing data
      debugPrint('🌐 LanguageSettingsScreen: Initializing service...');
      await _multilingualService.initialize();
      debugPrint('🌐 LanguageSettingsScreen: Service initialized');

      final languages = _multilingualService.getSupportedLanguages();
      final currentLang = _multilingualService.getCurrentLanguage();
      final learningSettings =
          _multilingualService.getLanguageLearningSettings();

      debugPrint(
          '🌐 LanguageSettingsScreen: Got ${languages.length} languages, current: $currentLang');

      setState(() {
        _supportedLanguages = languages;
        _currentLanguage = currentLang;
        _learningSettings = learningSettings;
        _isLoading = false;
      });
      debugPrint('🌐 LanguageSettingsScreen: State updated, loading complete');
    } catch (e, stackTrace) {
      debugPrint('❌ LanguageSettingsScreen: Error in _loadData: $e');
      debugPrint('❌ Stack trace: $stackTrace');
      // Fallback to default languages if initialization fails
      setState(() {
        _supportedLanguages = _multilingualService.getSupportedLanguages();
        _currentLanguage = 'en';
        _learningSettings = LanguageLearningSettings.defaultSettings();
        _isLoading = false;
      });
      if (mounted) {
        _showErrorSnackBar('Failed to load language settings: $e');
      }
    }
  }

  Future<void> _changeLanguage(String languageCode) async {
    try {
      // Convert language code to Locale
      final newLocale = _getLocaleFromLanguageCode(languageCode);

      // Update both MultilingualService and LanguageProvider
      await _multilingualService.changeLanguage(languageCode);

      if (mounted) {
        await context.read<LanguageProvider>().changeLanguage(newLocale);
      }

      setState(() {
        _currentLanguage = languageCode;
      });
      _showSuccessSnackBar('Language changed successfully');
    } catch (e) {
      _showErrorSnackBar('Failed to change language');
    }
  }

  /// Convert language code to full Locale
  Locale _getLocaleFromLanguageCode(String languageCode) {
    switch (languageCode) {
      case 'en':
        return const Locale('en', 'US');
      case 'es':
        return const Locale('es', 'ES');
      case 'fr':
        return const Locale('fr', 'FR');
      case 'de':
        return const Locale('de', 'DE');
      case 'zh':
        return const Locale('zh', 'CN');
      case 'ja':
        return const Locale('ja', 'JP');
      case 'pt':
        return const Locale('pt', 'BR');
      case 'ar':
        return const Locale('ar', 'SA');
      default:
        return const Locale('en', 'US');
    }
  }

  Future<void> _updateLearningSettings() async {
    try {
      await _multilingualService
          .updateLanguageLearningSettings(_learningSettings);
      _showSuccessSnackBar('Language learning settings updated');
    } catch (e) {
      _showErrorSnackBar('Failed to update settings');
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint(
        '🌐 LanguageSettingsScreen: build called, isLoading: $_isLoading');
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final secondary = theme.colorScheme.secondary;
    final tertiary = theme.colorScheme.tertiary;

    // Dark gradient theme matching onboarding/splash screens
    final darkGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFF1A1A2E), // Deep navy
        primary.withValues(alpha: 0.85),
        secondary.withValues(alpha: 0.75),
        tertiary.withValues(alpha: 0.65),
        const Color(0xFF16213E), // Dark blue
      ],
    );

    if (_isLoading) {
      debugPrint('🌐 LanguageSettingsScreen: Showing loading indicator');
      return Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: darkGradient,
          ),
          child: const Center(
              child: CircularProgressIndicator(color: Colors.white)),
        ),
      );
    }

    debugPrint(
        '🌐 LanguageSettingsScreen: Showing main content with ${_supportedLanguages.length} languages');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Language Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh Settings',
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: darkGradient,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCurrentLanguageCard(),
              const SizedBox(height: 16),
              _buildLanguageSelectionCard(),
              const SizedBox(height: 16),
              _buildLanguageLearningCard(),
              const SizedBox(height: 16),
              _buildTranslationCard(),
              const SizedBox(height: 32),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentLanguageCard() {
    final currentLang = _supportedLanguages.firstWhere(
      (lang) => lang.code == _currentLanguage,
      orElse: () => _supportedLanguages.first,
    );

    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Language',
              style: glassTextStyle(
                const TextStyle(fontSize: 18),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Text(
                currentLang.flag,
                style: const TextStyle(fontSize: 32),
              ),
              title: Text(
                currentLang.name,
                style: glassTextStyle(
                  Theme.of(context).textTheme.bodyLarge,
                  color: Colors.white,
                ),
              ),
              subtitle: Text(
                currentLang.nativeName,
                style: glassTextStyle(
                  Theme.of(context).textTheme.bodySmall,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              trailing: Icon(
                currentLang.isRTL
                    ? Icons.format_textdirection_r_to_l
                    : Icons.format_textdirection_l_to_r,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSelectionCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Language',
              style: glassTextStyle(
                const TextStyle(fontSize: 18),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: [
                for (final language in _supportedLanguages)
                  ButtonSegment(
                    value: language.code,
                    label: Text(language.name),
                    icon: Text(language.flag,
                        style: const TextStyle(fontSize: 18)),
                  ),
              ],
              selected: {_currentLanguage},
              onSelectionChanged: (selection) {
                final code = selection.first;
                _changeLanguage(code);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageLearningCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Language Learning',
              style: glassTextStyle(
                const TextStyle(fontSize: 18),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Language Learning'),
              subtitle: const Text('Learn new languages while studying'),
              value: _learningSettings.isEnabled,
              onChanged: (value) {
                setState(() {
                  _learningSettings =
                      _learningSettings.copyWith(isEnabled: value);
                });
              },
            ),
            if (_learningSettings.isEnabled) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Target Language',
                  border: OutlineInputBorder(),
                ),
                initialValue: _learningSettings.targetLanguage,
                items: _supportedLanguages
                    .map(
                      (lang) => DropdownMenuItem(
                        value: lang.code,
                        child: Text('${lang.flag} ${lang.name}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _learningSettings =
                          _learningSettings.copyWith(targetLanguage: value);
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Learning Level',
                  border: OutlineInputBorder(),
                ),
                initialValue: _learningSettings.learningLevel,
                items: const [
                  DropdownMenuItem(value: 'beginner', child: Text('Beginner')),
                  DropdownMenuItem(
                      value: 'intermediate', child: Text('Intermediate')),
                  DropdownMenuItem(value: 'advanced', child: Text('Advanced')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _learningSettings =
                          _learningSettings.copyWith(learningLevel: value);
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Daily Goal'),
                subtitle: Slider(
                  value: _learningSettings.dailyGoal.toDouble(),
                  min: 5,
                  max: 120,
                  divisions: 23,
                  label: '${_learningSettings.dailyGoal} minutes',
                  onChanged: (value) {
                    setState(() {
                      _learningSettings =
                          _learningSettings.copyWith(dailyGoal: value.round());
                    });
                  },
                ),
              ),
              SwitchListTile(
                title: const Text('Enable Translations'),
                subtitle: const Text('Show translations for study content'),
                value: _learningSettings.enableTranslations,
                onChanged: (value) {
                  setState(() {
                    _learningSettings =
                        _learningSettings.copyWith(enableTranslations: value);
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Show Phonetics'),
                subtitle: const Text('Display pronunciation guides'),
                value: _learningSettings.showPhonetics,
                onChanged: (value) {
                  setState(() {
                    _learningSettings =
                        _learningSettings.copyWith(showPhonetics: value);
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Voice Practice'),
                subtitle:
                    const Text('Practice pronunciation with voice recognition'),
                value: _learningSettings.enableVoicePractice,
                onChanged: (value) {
                  setState(() {
                    _learningSettings =
                        _learningSettings.copyWith(enableVoicePractice: value);
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Cultural Notes'),
                subtitle: const Text('Learn about cultural context'),
                value: _learningSettings.enableCulturalNotes,
                onChanged: (value) {
                  setState(() {
                    _learningSettings =
                        _learningSettings.copyWith(enableCulturalNotes: value);
                  });
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTranslationCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Translation Features',
              style: glassTextStyle(
                const TextStyle(fontSize: 18),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Text to Translate',
                border: OutlineInputBorder(),
                hintText: 'Enter text to translate...',
              ),
              maxLines: 3,
              onSubmitted: (text) async {
                if (text.isNotEmpty) {
                  final translation = await _multilingualService.translateText(
                    text: text,
                    targetLanguage: _currentLanguage,
                  );
                  _showTranslationResult(text, translation);
                }
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                const text = 'Hello, how are you?';
                final translation = await _multilingualService.translateText(
                  text: text,
                  targetLanguage: _currentLanguage,
                );
                _showTranslationResult(text, translation);
              },
              icon: const Icon(Icons.translate),
              label: const Text('Test Translation'),
            ),
          ],
        ),
      ),
    );
  }

  void _showTranslationResult(String original, String translation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Translation Result'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Original:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(original),
            const SizedBox(height: 16),
            const Text('Translation:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(translation),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: GlassButton(
        onPressed: _updateLearningSettings,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'Save Language Learning Settings',
            style: glassTextStyle(
              Theme.of(context).textTheme.bodyLarge,
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
