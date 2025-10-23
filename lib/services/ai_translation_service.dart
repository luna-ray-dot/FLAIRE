import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

/// Service for translating AI-generated content to user's selected language
///
/// Handles translation of:
/// - AI tutor responses
/// - Study materials
/// - Quiz questions and answers
/// - Achievement descriptions
/// - Notification messages
class AITranslationService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  // Cache for translated content to reduce API calls
  final Map<String, Map<String, String>> _translationCache = {};

  /// Translate AI-generated content to target language
  ///
  /// [content] - The text to translate
  /// [targetLanguage] - ISO 639-1 language code (e.g., 'es', 'fr', 'de')
  /// [sourceLanguage] - Source language (defaults to 'en')
  /// [contentType] - Type of content for context-aware translation
  Future<String> translateContent({
    required String content,
    required String targetLanguage,
    String sourceLanguage = 'en',
    ContentType contentType = ContentType.general,
  }) async {
    // Don't translate if target is same as source
    if (targetLanguage == sourceLanguage) return content;

    // Check cache first
    final cacheKey = _getCacheKey(content, targetLanguage);
    if (_translationCache.containsKey(targetLanguage) &&
        _translationCache[targetLanguage]!.containsKey(cacheKey)) {
      debugPrint('AITranslationService: Returning cached translation');
      return _translationCache[targetLanguage]![cacheKey]!;
    }

    try {
      debugPrint('AITranslationService: Translating to $targetLanguage');

      final result = await _functions
          .httpsCallable('translateAIContent')
          .call<Map<String, dynamic>>({
        'content': content,
        'targetLanguage': targetLanguage,
        'sourceLanguage': sourceLanguage,
        'contentType': contentType.name,
      });

      if (result.data['success'] == true) {
        final translatedText = result.data['translatedText'] as String;

        // Cache the translation
        _cacheTranslation(cacheKey, targetLanguage, translatedText);

        return translatedText;
      } else {
        throw Exception('Translation failed: ${result.data['error']}');
      }
    } catch (e) {
      debugPrint('AITranslationService: Error translating content: $e');
      // Return original content if translation fails
      return content;
    }
  }

  /// Translate batch of content items (more efficient)
  Future<List<String>> translateBatch({
    required List<String> contents,
    required String targetLanguage,
    String sourceLanguage = 'en',
    ContentType contentType = ContentType.general,
  }) async {
    if (targetLanguage == sourceLanguage) return contents;

    try {
      final result = await _functions
          .httpsCallable('translateAIContentBatch')
          .call<Map<String, dynamic>>({
        'contents': contents,
        'targetLanguage': targetLanguage,
        'sourceLanguage': sourceLanguage,
        'contentType': contentType.name,
      });

      if (result.data['success'] == true) {
        return List<String>.from(result.data['translatedTexts'] as List);
      } else {
        throw Exception('Batch translation failed: ${result.data['error']}');
      }
    } catch (e) {
      debugPrint('AITranslationService: Error in batch translation: $e');
      return contents; // Return original contents if translation fails
    }
  }

  /// Translate with AI context preservation
  ///
  /// This method uses AI to translate while preserving context, tone,
  /// and educational terminology accurately.
  Future<String> translateWithContext({
    required String content,
    required String targetLanguage,
    required String context, // e.g., "math lesson", "science quiz"
    String sourceLanguage = 'en',
  }) async {
    if (targetLanguage == sourceLanguage) return content;

    try {
      final result = await _functions
          .httpsCallable('translateWithAIContext')
          .call<Map<String, dynamic>>({
        'content': content,
        'targetLanguage': targetLanguage,
        'sourceLanguage': sourceLanguage,
        'context': context,
      });

      if (result.data['success'] == true) {
        return result.data['translatedText'] as String;
      } else {
        throw Exception('Context translation failed: ${result.data['error']}');
      }
    } catch (e) {
      debugPrint('AITranslationService: Error in context translation: $e');
      return content;
    }
  }

  /// Get supported languages for translation
  Future<List<String>> getSupportedLanguages() async {
    return [
      'en', // English
      'es', // Spanish
      'fr', // French
      'de', // German
      'zh', // Chinese
      'ja', // Japanese
      'pt', // Portuguese
      'ar', // Arabic
      'hi', // Hindi
      'ko', // Korean
      'it', // Italian
      'ru', // Russian
    ];
  }

  /// Clear translation cache
  void clearCache() {
    _translationCache.clear();
    debugPrint('AITranslationService: Cache cleared');
  }

  /// Clear cache for specific language
  void clearLanguageCache(String language) {
    _translationCache.remove(language);
    debugPrint('AITranslationService: Cache cleared for $language');
  }

  // Private methods

  String _getCacheKey(String content, String targetLanguage) {
    // Use first 100 chars and hash for cache key
    final prefix = content.length > 100 ? content.substring(0, 100) : content;
    return '${prefix.hashCode}_$targetLanguage';
  }

  void _cacheTranslation(String key, String language, String translation) {
    if (!_translationCache.containsKey(language)) {
      _translationCache[language] = {};
    }
    _translationCache[language]![key] = translation;

    // Limit cache size per language (100 items)
    if (_translationCache[language]!.length > 100) {
      final firstKey = _translationCache[language]!.keys.first;
      _translationCache[language]!.remove(firstKey);
    }
  }
}

/// Content type for context-aware translation
enum ContentType {
  general, // General content
  aiTutor, // AI tutor responses
  quiz, // Quiz questions
  flashcard, // Flashcard content
  achievement, // Achievement descriptions
  notification, // Notification messages
  studyMaterial, // Study materials
  explanation, // Educational explanations
  feedback, // User feedback
}

/// Translation result model
class TranslationResult {
  final String originalText;
  final String translatedText;
  final String sourceLanguage;
  final String targetLanguage;
  final ContentType contentType;
  final DateTime timestamp;
  final bool fromCache;

  TranslationResult({
    required this.originalText,
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.contentType,
    required this.timestamp,
    this.fromCache = false,
  });

  Map<String, dynamic> toJson() => {
        'originalText': originalText,
        'translatedText': translatedText,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
        'contentType': contentType.name,
        'timestamp': timestamp.toIso8601String(),
        'fromCache': fromCache,
      };
}
