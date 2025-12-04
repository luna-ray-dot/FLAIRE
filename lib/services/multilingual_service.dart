import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:translator/translator.dart';
import '../models/multilingual.dart';
import '../utils/logger.dart';

/// Multilingual service for localization, translation, and language learning
class MultilingualService {
  factory MultilingualService() => _instance;
  MultilingualService._internal();
  static final MultilingualService _instance = MultilingualService._internal();

  late SharedPreferences _prefs;

  bool _isInitialized = false;
  String _currentLanguage = 'en';
  final Map<String, Map<String, String>> _translations = {};
  List<SupportedLanguage> _supportedLanguages = [];
  LanguageLearningSettings _learningSettings =
      LanguageLearningSettings.defaultSettings();

  /// Initialize multilingual service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize preferences
      _prefs = await SharedPreferences.getInstance();

      // Load current language
      await _loadCurrentLanguage();

      // Load supported languages
      await _loadSupportedLanguages();

      // Load translations
      await _loadTranslations();

      // Load language learning settings
      await _loadLanguageLearningSettings();

      _isInitialized = true;
      Logger.info('Multilingual service initialized successfully');
    } catch (e) {
      Logger.error('Error initializing multilingual service: $e');
      rethrow;
    }
  }

  /// Load current language from storage
  Future<void> _loadCurrentLanguage() async {
    try {
      final prefs = _prefs;
      _currentLanguage = prefs.getString('current_language') ?? 'en';
    } catch (e) {
      Logger.error('Error loading current language: $e');
    }
  }

  /// Load supported languages
  Future<void> _loadSupportedLanguages() async {
    try {
      _supportedLanguages = [
        SupportedLanguage(
          code: 'en',
          name: 'English',
          nativeName: 'English',
          flag: '🇺🇸',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'es',
          name: 'Spanish',
          nativeName: 'Español',
          flag: '🇪🇸',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'fr',
          name: 'French',
          nativeName: 'Français',
          flag: '🇫🇷',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'de',
          name: 'German',
          nativeName: 'Deutsch',
          flag: '🇩🇪',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'it',
          name: 'Italian',
          nativeName: 'Italiano',
          flag: '🇮🇹',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'pt',
          name: 'Portuguese',
          nativeName: 'Português',
          flag: '🇵🇹',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'ru',
          name: 'Russian',
          nativeName: 'Русский',
          flag: '🇷🇺',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'zh',
          name: 'Chinese',
          nativeName: '中文',
          flag: '🇨🇳',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'ja',
          name: 'Japanese',
          nativeName: '日本語',
          flag: '🇯🇵',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'ko',
          name: 'Korean',
          nativeName: '한국어',
          flag: '🇰🇷',
          isRTL: false,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'ar',
          name: 'Arabic',
          nativeName: 'العربية',
          flag: '🇸🇦',
          isRTL: true,
          isAvailable: true,
        ),
        SupportedLanguage(
          code: 'hi',
          name: 'Hindi',
          nativeName: 'हिन्दी',
          flag: '🇮🇳',
          isRTL: false,
          isAvailable: true,
        ),
      ];
    } catch (e) {
      Logger.error('Error loading supported languages: $e');
    }
  }

  /// Load translations
  Future<void> _loadTranslations() async {
    try {
      // Load default English translations
      _translations['en'] = await _loadLanguageTranslations('en');

      // Load current language translations
      if (_currentLanguage != 'en') {
        _translations[_currentLanguage] =
            await _loadLanguageTranslations(_currentLanguage);
      }
    } catch (e) {
      Logger.error('Error loading translations: $e');
    }
  }

  /// Load translations for a specific language
  Future<Map<String, String>> _loadLanguageTranslations(
      String languageCode) async {
    try {
      // This would typically load from a JSON file or API
      // For now, return a basic set of translations
      return _getDefaultTranslations(languageCode);
    } catch (e) {
      Logger.error('Error loading translations for $languageCode: $e');
      return {};
    }
  }

  /// Get default translations for a language
  Map<String, String> _getDefaultTranslations(String languageCode) {
    switch (languageCode) {
      case 'en':
        return {
          'app_title': 'FLAIRE',
          'study': 'Study',
          'battle': 'Battle',
          'profile': 'Profile',
          'settings': 'Settings',
          'flashcards': 'Flashcards',
          'exams': 'Exams',
          'reviews': 'Reviews',
          'achievements': 'Achievements',
          'leaderboard': 'Leaderboard',
          'start_study': 'Start Study',
          'join_battle': 'Join Battle',
          'create_battle': 'Create Battle',
          'view_profile': 'View Profile',
          'edit_profile': 'Edit Profile',
          'change_language': 'Change Language',
          'select_language': 'Select Language',
          'save': 'Save',
          'cancel': 'Cancel',
          'confirm': 'Confirm',
          'delete': 'Delete',
          'edit': 'Edit',
          'add': 'Add',
          'remove': 'Remove',
          'search': 'Search',
          'filter': 'Filter',
          'sort': 'Sort',
          'loading': 'Loading...',
          'error': 'Error',
          'success': 'Success',
          'warning': 'Warning',
          'info': 'Info',
        };
      case 'es':
        return {
          'app_title': 'FLAIRE',
          'study': 'Estudiar',
          'battle': 'Batalla',
          'profile': 'Perfil',
          'settings': 'Configuración',
          'flashcards': 'Tarjetas',
          'exams': 'Exámenes',
          'reviews': 'Repasos',
          'achievements': 'Logros',
          'leaderboard': 'Tabla de Posiciones',
          'start_study': 'Comenzar Estudio',
          'join_battle': 'Unirse a Batalla',
          'create_battle': 'Crear Batalla',
          'view_profile': 'Ver Perfil',
          'edit_profile': 'Editar Perfil',
          'change_language': 'Cambiar Idioma',
          'select_language': 'Seleccionar Idioma',
          'save': 'Guardar',
          'cancel': 'Cancelar',
          'confirm': 'Confirmar',
          'delete': 'Eliminar',
          'edit': 'Editar',
          'add': 'Agregar',
          'remove': 'Quitar',
          'search': 'Buscar',
          'filter': 'Filtrar',
          'sort': 'Ordenar',
          'loading': 'Cargando...',
          'error': 'Error',
          'success': 'Éxito',
          'warning': 'Advertencia',
          'info': 'Información',
        };
      case 'fr':
        return {
          'app_title': 'FLAIRE',
          'study': 'Étudier',
          'battle': 'Bataille',
          'profile': 'Profil',
          'settings': 'Paramètres',
          'flashcards': 'Cartes',
          'exams': 'Examens',
          'reviews': 'Révisions',
          'achievements': 'Réalisations',
          'leaderboard': 'Classement',
          'start_study': 'Commencer l\'Étude',
          'join_battle': 'Rejoindre la Bataille',
          'create_battle': 'Créer une Bataille',
          'view_profile': 'Voir le Profil',
          'edit_profile': 'Modifier le Profil',
          'change_language': 'Changer de Langue',
          'select_language': 'Sélectionner la Langue',
          'save': 'Enregistrer',
          'cancel': 'Annuler',
          'confirm': 'Confirmer',
          'delete': 'Supprimer',
          'edit': 'Modifier',
          'add': 'Ajouter',
          'remove': 'Supprimer',
          'search': 'Rechercher',
          'filter': 'Filtrer',
          'sort': 'Trier',
          'loading': 'Chargement...',
          'error': 'Erreur',
          'success': 'Succès',
          'warning': 'Avertissement',
          'info': 'Information',
        };
      default:
        return _getDefaultTranslations('en');
    }
  }

  /// Load language learning settings
  Future<void> _loadLanguageLearningSettings() async {
    try {
      final prefs = _prefs;

      _learningSettings = LanguageLearningSettings(
        isEnabled: prefs.getBool('language_learning_enabled') ?? false,
        targetLanguage: prefs.getString('target_language') ?? 'en',
        nativeLanguage: prefs.getString('native_language') ?? 'en',
        learningLevel: prefs.getString('learning_level') ?? 'beginner',
        dailyGoal: prefs.getInt('daily_goal') ?? 30,
        studyTime: prefs.getInt('study_time') ?? 15,
        enableTranslations: prefs.getBool('enable_translations') ?? true,
        showPhonetics: prefs.getBool('show_phonetics') ?? false,
        enableVoicePractice: prefs.getBool('enable_voice_practice') ?? false,
        enableCulturalNotes: prefs.getBool('enable_cultural_notes') ?? true,
        progressTracking: prefs.getBool('progress_tracking') ?? true,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error loading language learning settings: $e');
    }
  }

  /// Save language learning settings
  Future<void> _saveLanguageLearningSettings() async {
    try {
      final prefs = _prefs;

      await prefs.setBool(
          'language_learning_enabled', _learningSettings.isEnabled);
      await prefs.setString(
          'target_language', _learningSettings.targetLanguage);
      await prefs.setString(
          'native_language', _learningSettings.nativeLanguage);
      await prefs.setString('learning_level', _learningSettings.learningLevel);
      await prefs.setInt('daily_goal', _learningSettings.dailyGoal);
      await prefs.setInt('study_time', _learningSettings.studyTime);
      await prefs.setBool(
          'enable_translations', _learningSettings.enableTranslations);
      await prefs.setBool('show_phonetics', _learningSettings.showPhonetics);
      await prefs.setBool(
          'enable_voice_practice', _learningSettings.enableVoicePractice);
      await prefs.setBool(
          'enable_cultural_notes', _learningSettings.enableCulturalNotes);
      await prefs.setBool(
          'progress_tracking', _learningSettings.progressTracking);
    } catch (e) {
      Logger.error('Error saving language learning settings: $e');
    }
  }

  /// Get translated text
  String translate(String key, {Map<String, String>? parameters}) {
    try {
      final translation = _translations[_currentLanguage]?[key] ??
          _translations['en']?[key] ??
          key;

      if (parameters != null) {
        String result = translation;
        parameters.forEach((key, value) {
          result = result.replaceAll('{$key}', value);
        });
        return result;
      }

      return translation;
    } catch (e) {
      Logger.error('Error translating key $key: $e');
      return key;
    }
  }

  /// Change language
  Future<void> changeLanguage(String languageCode) async {
    try {
      if (!_isLanguageSupported(languageCode)) {
        throw Exception('Language $languageCode is not supported');
      }

      _currentLanguage = languageCode;

      // Load translations for new language if not already loaded
      if (!_translations.containsKey(languageCode)) {
        _translations[languageCode] =
            await _loadLanguageTranslations(languageCode);
      }

      // Save current language
      final prefs = _prefs;
      await prefs.setString('current_language', languageCode);

      Logger.info('Language changed to $languageCode');
    } catch (e) {
      Logger.error('Error changing language: $e');
      rethrow;
    }
  }

  /// Check if language is supported
  bool _isLanguageSupported(String languageCode) {
    return _supportedLanguages
        .any((lang) => lang.code == languageCode && lang.isAvailable);
  }

  /// Get supported languages
  List<SupportedLanguage> getSupportedLanguages() {
    // If not initialized, return default languages
    if (!_isInitialized || _supportedLanguages.isEmpty) {
      return _getDefaultSupportedLanguages();
    }
    return _supportedLanguages.where((lang) => lang.isAvailable).toList();
  }

  /// Get default supported languages (fallback when not initialized)
  List<SupportedLanguage> _getDefaultSupportedLanguages() {
    return [
      SupportedLanguage(
        code: 'en',
        name: 'English',
        nativeName: 'English',
        flag: '🇺🇸',
        isRTL: false,
        isAvailable: true,
      ),
      SupportedLanguage(
        code: 'es',
        name: 'Spanish',
        nativeName: 'Español',
        flag: '🇪🇸',
        isRTL: false,
        isAvailable: true,
      ),
      SupportedLanguage(
        code: 'fr',
        name: 'French',
        nativeName: 'Français',
        flag: '🇫🇷',
        isRTL: false,
        isAvailable: true,
      ),
      SupportedLanguage(
        code: 'de',
        name: 'German',
        nativeName: 'Deutsch',
        flag: '🇩🇪',
        isRTL: false,
        isAvailable: true,
      ),
      SupportedLanguage(
        code: 'zh',
        name: 'Chinese',
        nativeName: '中文',
        flag: '🇨🇳',
        isRTL: false,
        isAvailable: true,
      ),
      SupportedLanguage(
        code: 'ja',
        name: 'Japanese',
        nativeName: '日本語',
        flag: '🇯🇵',
        isRTL: false,
        isAvailable: true,
      ),
      SupportedLanguage(
        code: 'pt',
        name: 'Portuguese',
        nativeName: 'Português',
        flag: '🇧🇷',
        isRTL: false,
        isAvailable: true,
      ),
      SupportedLanguage(
        code: 'ar',
        name: 'Arabic',
        nativeName: 'العربية',
        flag: '🇸🇦',
        isRTL: true,
        isAvailable: true,
      ),
    ];
  }

  /// Get current language
  String getCurrentLanguage() {
    return _currentLanguage;
  }

  /// Get current language info
  SupportedLanguage? getCurrentLanguageInfo() {
    return _supportedLanguages.firstWhere(
      (lang) => lang.code == _currentLanguage,
      orElse: () => _supportedLanguages.first,
    );
  }

  /// Check if current language is RTL
  bool isCurrentLanguageRTL() {
    return getCurrentLanguageInfo()?.isRTL ?? false;
  }

  /// Translate text using Google Translate API
  Future<String> translateText({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    try {
      // Import translator package at top of file
      final translator = GoogleTranslator();

      // Detect source language if not provided
      final from = sourceLanguage ?? 'auto';

      // Perform translation
      final translation = await translator.translate(
        text,
        from: from,
        to: targetLanguage,
      );

      return translation.text;
    } catch (e) {
      Logger.error('Error translating text: $e');
      // Fallback to original text if translation fails
      return text;
    }
  }

  /// Get language learning progress
  Future<LanguageLearningProgress> getLanguageLearningProgress() async {
    try {
      // This would fetch from a database or API
      return LanguageLearningProgress(
        userId: 'current_user',
        targetLanguage: _learningSettings.targetLanguage,
        nativeLanguage: _learningSettings.nativeLanguage,
        currentLevel: _learningSettings.learningLevel,
        totalStudyTime: 0,
        vocabularyLearned: 0,
        grammarLessonsCompleted: 0,
        speakingPracticeTime: 0,
        listeningPracticeTime: 0,
        readingPracticeTime: 0,
        writingPracticeTime: 0,
        streak: 0,
        lastStudyDate: DateTime.now(),
        achievements: [],
        weakAreas: [],
        strongAreas: [],
        nextGoals: [],
        progressPercentage: 0.0,
        estimatedTimeToNextLevel: 0,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error getting language learning progress: $e');
      return LanguageLearningProgress.empty();
    }
  }

  /// Update language learning progress
  Future<void> updateLanguageLearningProgress({
    required String activity,
    required int timeSpent,
    required int score,
  }) async {
    try {
      // This would update the database
      Logger.info(
          'Updated language learning progress: $activity, $timeSpent minutes, score: $score');
    } catch (e) {
      Logger.error('Error updating language learning progress: $e');
    }
  }

  /// Get vocabulary for language learning from Firestore
  Future<List<VocabularyItem>> getVocabulary({
    required String language,
    int limit = 50,
    String? category,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Build query
      Query query = firestore
          .collection('vocabulary')
          .where('language', isEqualTo: language)
          .orderBy('difficulty')
          .limit(limit);

      // Apply category filter if provided
      if (category != null) {
        query = firestore
            .collection('vocabulary')
            .where('language', isEqualTo: language)
            .where('category', isEqualTo: category)
            .orderBy('difficulty')
            .limit(limit);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return VocabularyItem.fromMap({...data, 'id': doc.id});
        }).toList();
      }

      // If no Firestore data, return minimal default vocabulary
      return _getDefaultVocabulary(language, category, limit);
    } catch (e) {
      Logger.error('Error getting vocabulary: $e');
      return _getDefaultVocabulary(language, category, limit);
    }
  }

  /// Get default vocabulary as fallback
  List<VocabularyItem> _getDefaultVocabulary(
      String language, String? category, int limit) {
    final vocabulary = <VocabularyItem>[];

    switch (language) {
      case 'es':
        vocabulary.addAll([
          VocabularyItem(
            id: 'vocab_es_1',
            word: 'hola',
            translation: 'hello',
            pronunciation: 'OH-lah',
            category: 'greetings',
            difficulty: 'beginner',
            example: 'Hola, ¿cómo estás?',
            exampleTranslation: 'Hello, how are you?',
            audioUrl: null,
            imageUrl: null,
            isLearned: false,
            lastReviewed: null,
            reviewCount: 0,
            correctCount: 0,
            createdAt: DateTime.now(),
          ),
          VocabularyItem(
            id: 'vocab_es_2',
            word: 'gracias',
            translation: 'thank you',
            pronunciation: 'GRAH-see-ahs',
            category: 'greetings',
            difficulty: 'beginner',
            example: 'Gracias por tu ayuda.',
            exampleTranslation: 'Thank you for your help.',
            audioUrl: null,
            imageUrl: null,
            isLearned: false,
            lastReviewed: null,
            reviewCount: 0,
            correctCount: 0,
            createdAt: DateTime.now(),
          ),
          VocabularyItem(
            id: 'vocab_es_3',
            word: 'adiós',
            translation: 'goodbye',
            pronunciation: 'ah-dee-OHS',
            category: 'greetings',
            difficulty: 'beginner',
            example: 'Adiós, hasta luego.',
            exampleTranslation: 'Goodbye, see you later.',
            audioUrl: null,
            imageUrl: null,
            isLearned: false,
            lastReviewed: null,
            reviewCount: 0,
            correctCount: 0,
            createdAt: DateTime.now(),
          ),
        ]);
        break;
      case 'fr':
        vocabulary.addAll([
          VocabularyItem(
            id: 'vocab_fr_1',
            word: 'bonjour',
            translation: 'hello',
            pronunciation: 'bon-ZHOOR',
            category: 'greetings',
            difficulty: 'beginner',
            example: 'Bonjour, comment allez-vous?',
            exampleTranslation: 'Hello, how are you?',
            audioUrl: null,
            imageUrl: null,
            isLearned: false,
            lastReviewed: null,
            reviewCount: 0,
            correctCount: 0,
            createdAt: DateTime.now(),
          ),
          VocabularyItem(
            id: 'vocab_fr_2',
            word: 'merci',
            translation: 'thank you',
            pronunciation: 'mehr-SEE',
            category: 'greetings',
            difficulty: 'beginner',
            example: 'Merci beaucoup.',
            exampleTranslation: 'Thank you very much.',
            audioUrl: null,
            imageUrl: null,
            isLearned: false,
            lastReviewed: null,
            reviewCount: 0,
            correctCount: 0,
            createdAt: DateTime.now(),
          ),
        ]);
        break;
      default:
        // Return empty list for unsupported languages
        break;
    }

    if (category != null) {
      vocabulary.removeWhere((item) => item.category != category);
    }

    return vocabulary.take(limit).toList();
  }

  /// Get grammar lessons from Firestore
  Future<List<GrammarLesson>> getGrammarLessons({
    required String language,
    String? level,
    int limit = 20,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Build query
      Query query = firestore
          .collection('grammar_lessons')
          .where('language', isEqualTo: language)
          .orderBy('level')
          .limit(limit);

      // Apply level filter if provided
      if (level != null) {
        query = firestore
            .collection('grammar_lessons')
            .where('language', isEqualTo: language)
            .where('level', isEqualTo: level)
            .orderBy('createdAt', descending: true)
            .limit(limit);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return GrammarLesson.fromMap({...data, 'id': doc.id});
        }).toList();
      }

      // If no Firestore data, return default lessons
      return _getDefaultGrammarLessons(language, level, limit);
    } catch (e) {
      Logger.error('Error getting grammar lessons: $e');
      return _getDefaultGrammarLessons(language, level, limit);
    }
  }

  /// Get default grammar lessons as fallback
  List<GrammarLesson> _getDefaultGrammarLessons(
      String language, String? level, int limit) {
    final lessons = <GrammarLesson>[];

    switch (language) {
      case 'es':
        lessons.addAll([
          GrammarLesson(
            id: 'grammar_es_1',
            title: 'Present Tense',
            description: 'Learn how to use the present tense in Spanish',
            content:
                'The present tense is used to describe actions that are happening now or habitual actions.',
            examples: [
              'Yo hablo español. (I speak Spanish)',
              'Tú comes pizza. (You eat pizza)',
              'Él vive en Madrid. (He lives in Madrid)',
            ],
            level: 'beginner',
            category: 'verbs',
            estimatedTime: 15,
            isCompleted: false,
            score: 0,
            createdAt: DateTime.now(),
          ),
          GrammarLesson(
            id: 'grammar_es_2',
            title: 'Articles (El, La, Los, Las)',
            description: 'Learn about Spanish definite articles',
            content:
                'Spanish articles agree with the noun in gender and number.',
            examples: [
              'El libro (The book - masculine singular)',
              'La mesa (The table - feminine singular)',
              'Los libros (The books - masculine plural)',
              'Las mesas (The tables - feminine plural)',
            ],
            level: 'beginner',
            category: 'grammar',
            estimatedTime: 10,
            isCompleted: false,
            score: 0,
            createdAt: DateTime.now(),
          ),
        ]);
        break;
      case 'fr':
        lessons.addAll([
          GrammarLesson(
            id: 'grammar_fr_1',
            title: 'Present Tense (Le Présent)',
            description: 'Learn French present tense conjugation',
            content:
                'The French present tense is used for actions happening now or regularly.',
            examples: [
              'Je parle français. (I speak French)',
              'Tu manges. (You eat)',
              'Il habite à Paris. (He lives in Paris)',
            ],
            level: 'beginner',
            category: 'verbs',
            estimatedTime: 15,
            isCompleted: false,
            score: 0,
            createdAt: DateTime.now(),
          ),
        ]);
        break;
      default:
        break;
    }

    if (level != null) {
      lessons.removeWhere((lesson) => lesson.level != level);
    }

    return lessons.take(limit).toList();
  }

  /// Get cultural notes from Firestore
  Future<List<CulturalNote>> getCulturalNotes({
    required String language,
    String? topic,
    int limit = 20,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Build query
      Query query = firestore
          .collection('cultural_notes')
          .where('language', isEqualTo: language)
          .orderBy('importance')
          .limit(limit);

      // Apply topic filter if provided
      if (topic != null) {
        query = firestore
            .collection('cultural_notes')
            .where('language', isEqualTo: language)
            .where('topic', isEqualTo: topic)
            .orderBy('importance')
            .limit(limit);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return CulturalNote.fromMap({...data, 'id': doc.id});
        }).toList();
      }

      // If no Firestore data, return default notes
      return _getDefaultCulturalNotes(language, topic, limit);
    } catch (e) {
      Logger.error('Error getting cultural notes: $e');
      return _getDefaultCulturalNotes(language, topic, limit);
    }
  }

  /// Get default cultural notes as fallback
  List<CulturalNote> _getDefaultCulturalNotes(
      String language, String? topic, int limit) {
    final notes = <CulturalNote>[];

    switch (language) {
      case 'es':
        notes.addAll([
          CulturalNote(
            id: 'culture_es_1',
            title: 'Greeting Customs',
            content:
                'In Spanish-speaking countries, it is common to greet people with a kiss on the cheek (un beso). This is typical among friends and family.',
            topic: 'greetings',
            country: 'Spain',
            importance: 'high',
            isRead: false,
            createdAt: DateTime.now(),
          ),
          CulturalNote(
            id: 'culture_es_2',
            title: 'Meal Times',
            content:
                'In Spain, lunch (la comida) is typically eaten between 2-4 PM, and dinner (la cena) is served late, often after 9 PM.',
            topic: 'customs',
            country: 'Spain',
            importance: 'medium',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        ]);
        break;
      case 'fr':
        notes.addAll([
          CulturalNote(
            id: 'culture_fr_1',
            title: 'La Bise - French Greeting',
            content:
                'La bise is the French custom of greeting with kisses on both cheeks. The number of kisses varies by region.',
            topic: 'greetings',
            country: 'France',
            importance: 'high',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        ]);
        break;
      default:
        break;
    }

    if (topic != null) {
      notes.removeWhere((note) => note.topic != topic);
    }

    return notes.take(limit).toList();
  }

  /// Update language learning settings
  Future<void> updateLanguageLearningSettings(
      LanguageLearningSettings settings) async {
    try {
      _learningSettings = settings;
      await _saveLanguageLearningSettings();
    } catch (e) {
      Logger.error('Error updating language learning settings: $e');
      rethrow;
    }
  }

  /// Get language learning settings
  LanguageLearningSettings getLanguageLearningSettings() {
    return _learningSettings;
  }

  /// Check if language learning is enabled
  bool isLanguageLearningEnabled() {
    return _learningSettings.isEnabled;
  }

  /// Enable language learning
  Future<void> enableLanguageLearning() async {
    try {
      _learningSettings = _learningSettings.copyWith(isEnabled: true);
      await _saveLanguageLearningSettings();
    } catch (e) {
      Logger.error('Error enabling language learning: $e');
      rethrow;
    }
  }

  /// Disable language learning
  Future<void> disableLanguageLearning() async {
    try {
      _learningSettings = _learningSettings.copyWith(isEnabled: false);
      await _saveLanguageLearningSettings();
    } catch (e) {
      Logger.error('Error disabling language learning: $e');
      rethrow;
    }
  }

  /// Get language learning recommendations
  Future<List<LanguageLearningRecommendation>>
      getLanguageLearningRecommendations() async {
    try {
      final recommendations = <LanguageLearningRecommendation>[];

      // Get current progress
      final progress = await getLanguageLearningProgress();

      // Generate recommendations based on progress
      if (progress.vocabularyLearned < 100) {
        recommendations.add(LanguageLearningRecommendation(
          id: 'vocab_1',
          type: 'vocabulary',
          title: 'Learn Basic Vocabulary',
          description: 'Start with common words and phrases',
          priority: 'high',
          estimatedTime: 15,
          resources: ['vocabulary_flashcards', 'word_lists'],
          reasoning: 'You need to build a foundation of basic vocabulary',
        ));
      }

      if (progress.grammarLessonsCompleted < 5) {
        recommendations.add(LanguageLearningRecommendation(
          id: 'grammar_1',
          type: 'grammar',
          title: 'Study Basic Grammar',
          description: 'Learn essential grammar rules',
          priority: 'medium',
          estimatedTime: 20,
          resources: ['grammar_lessons', 'practice_exercises'],
          reasoning: 'Grammar is essential for proper communication',
        ));
      }

      if (progress.speakingPracticeTime < 30) {
        recommendations.add(LanguageLearningRecommendation(
          id: 'speaking_1',
          type: 'speaking',
          title: 'Practice Speaking',
          description: 'Improve your pronunciation and fluency',
          priority: 'medium',
          estimatedTime: 25,
          resources: ['voice_practice', 'conversation_partners'],
          reasoning:
              'Speaking practice helps with pronunciation and confidence',
        ));
      }

      return recommendations;
    } catch (e) {
      Logger.error('Error getting language learning recommendations: $e');
      return [];
    }
  }

  /// Get language learning statistics
  Future<LanguageLearningStats> getLanguageLearningStats() async {
    try {
      final progress = await getLanguageLearningProgress();

      return LanguageLearningStats(
        totalStudyTime: progress.totalStudyTime,
        vocabularyLearned: progress.vocabularyLearned,
        grammarLessonsCompleted: progress.grammarLessonsCompleted,
        speakingPracticeTime: progress.speakingPracticeTime,
        listeningPracticeTime: progress.listeningPracticeTime,
        readingPracticeTime: progress.readingPracticeTime,
        writingPracticeTime: progress.writingPracticeTime,
        currentStreak: progress.streak,
        longestStreak: progress.streak,
        totalSessions: 0,
        averageSessionTime: 0,
        accuracy: 0.0,
        fluency: 0.0,
        confidence: 0.0,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error getting language learning stats: $e');
      return LanguageLearningStats.empty();
    }
  }

  /// Get current language as SupportedLanguage (alias)
  SupportedLanguage? getCurrentLanguageAsObject() {
    return getCurrentLanguageInfo();
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;
}
