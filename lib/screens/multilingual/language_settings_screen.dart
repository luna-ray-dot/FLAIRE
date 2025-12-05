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

  // Translation feature state
  final TextEditingController _translationController = TextEditingController();
  String _sourceLanguage = 'auto'; // Auto-detect by default
  String _targetLanguage = 'en';
  String _translatedText = '';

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

  @override
  void dispose() {
    _translationController.dispose();
    super.dispose();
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

    // Pure dark gradient theme matching onboarding/splash screens
    final darkGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFF0A0E27), // Very dark navy
        const Color(0xFF1A1A2E), // Deep navy
        const Color(0xFF16213E), // Dark blue
        const Color(0xFF1A237E), // Deep indigo
        const Color(0xFF0D1B2A), // Darkest blue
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
        opacity: 0.35, // Much higher opacity for dark background
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1A1A2E)
                .withValues(alpha: 0.95), // Very dark navy, almost solid
            const Color(0xFF16213E).withValues(alpha: 0.90), // Dark blue
          ],
        ),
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
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              subtitle: Text(
                currentLang.nativeName,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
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
        opacity: 0.35, // Much higher opacity for dark background
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1A1A2E)
                .withValues(alpha: 0.95), // Very dark navy, almost solid
            const Color(0xFF16213E).withValues(alpha: 0.90), // Dark blue
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Language',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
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
        opacity: 0.35, // Much higher opacity for dark background
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1A1A2E)
                .withValues(alpha: 0.95), // Very dark navy, almost solid
            const Color(0xFF16213E).withValues(alpha: 0.90), // Dark blue
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Language Learning',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Language Learning',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text('Learn new languages while studying',
                  style: TextStyle(color: Colors.white70)),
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
        opacity: 0.35, // Much higher opacity for dark background
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1A1A2E)
                .withValues(alpha: 0.95), // Very dark navy, almost solid
            const Color(0xFF16213E).withValues(alpha: 0.90), // Dark blue
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Translation Features',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Source Language Selector
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _sourceLanguage,
                    dropdownColor: const Color(0xFF1A1A2E),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: 'From',
                      labelStyle:
                          TextStyle(color: Colors.white70, fontSize: 11),
                      border: OutlineInputBorder(),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white30),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'auto',
                        child: Text('Auto',
                            style:
                                TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                      ..._supportedLanguages.map((lang) {
                        return DropdownMenuItem(
                          value: lang.code,
                          child: Text('${lang.flag} ${lang.name}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12)),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _sourceLanguage = value;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 40, minHeight: 40),
                  icon: const Icon(Icons.swap_horiz, color: Colors.white),
                  onPressed: () {
                    if (_sourceLanguage != 'auto') {
                      setState(() {
                        final temp = _sourceLanguage;
                        _sourceLanguage = _targetLanguage;
                        _targetLanguage = temp;
                      });
                    }
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _targetLanguage,
                    dropdownColor: const Color(0xFF1A1A2E),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: 'To',
                      labelStyle:
                          TextStyle(color: Colors.white70, fontSize: 11),
                      border: OutlineInputBorder(),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white30),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    items: _supportedLanguages.map((lang) {
                      return DropdownMenuItem(
                        value: lang.code,
                        child: Text('${lang.flag} ${lang.name}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _targetLanguage = value;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Input Text Field
            TextField(
              controller: _translationController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Text to Translate',
                labelStyle: TextStyle(color: Colors.white70),
                border: OutlineInputBorder(),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white30),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white),
                ),
                hintText: 'Enter text to translate...',
                hintStyle: TextStyle(color: Colors.white38),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // Translate Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final text = _translationController.text.trim();
                  if (text.isEmpty) {
                    _showErrorSnackBar('Please enter text to translate');
                    return;
                  }

                  try {
                    // Show loading indicator
                    setState(() {
                      _translatedText = 'Translating...';
                    });

                    final translation =
                        await _multilingualService.translateText(
                      text: text,
                      targetLanguage: _targetLanguage,
                      sourceLanguage:
                          _sourceLanguage == 'auto' ? null : _sourceLanguage,
                    );

                    setState(() {
                      _translatedText = translation;
                    });
                  } catch (e) {
                    setState(() {
                      _translatedText = '';
                    });
                    _showErrorSnackBar('Translation failed: $e');
                  }
                },
                icon: const Icon(Icons.translate),
                label: const Text('Translate'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),

            // Translation Result
            if (_translatedText.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white30),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Translation:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _translatedText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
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
