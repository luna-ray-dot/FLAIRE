import 'dart:convert';
import 'package:flutter/foundation.dart';
// import 'dart:math'; // Not used currently
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/environment_config.dart';
import '../models/ai_insights.dart';
import '../models/ai_tutoring.dart';
// Hide StudyRecommendation to avoid ambiguity; keep import commented until needed
// import '../models/learning_analytics.dart' hide StudyRecommendation;
import '../utils/logger.dart';

/// Advanced AI Service for intelligent study assistance
class AdvancedAIService extends ChangeNotifier {
  factory AdvancedAIService() => _instance;
  AdvancedAIService._internal();
  static final AdvancedAIService _instance = AdvancedAIService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // UI state for consumers
  bool isLoading = false;
  bool hasError = false;
  String? errorMessage;

  // Tutoring history state
  final List<TutoringSession> tutoringHistory = [];
  // Learning paths and study schedule state
  final List<LearningPath> learningPaths = [];
  final List<StudySession> studySchedule = [];

  // AI Service Configuration
  static const String _openaiBaseUrl = 'https://api.openai.com/v1';

  // ✅ SOLUTION 2: Image generation rate limiting (3 per day)
  static const int _maxImagesPerDay = 3;
  static const String _imageCountKey = 'ai_image_generation_count';
  static const String _imageDateKey = 'ai_image_generation_date';

  // ✅ SOLUTION 3: Rate limit persistence keys
  static const String _questionCountKey = 'ai_question_count';
  static const String _questionHourStartKey = 'ai_question_hour_start';
  static const String _lastQuestionTimeKey = 'ai_last_question_time';

  // ✅ OFFLINE STORAGE: Local cache persistence key
  static const String _offlineCacheKey = 'ai_tutoring_offline_cache';
  static const String _lastSyncTimeKey = 'ai_tutoring_last_sync';

  // Get API key from environment configuration
  String? get _apiKey {
    try {
      return EnvironmentConfig.openAIApiKey;
    } catch (e) {
      Logger.error('AI API key not available: $e');
      return null;
    }
  }

  /// Generate personalized study schedule based on user patterns
  Future<StudySchedule> generatePersonalizedSchedule({
    required String userId,
    required List<String> subjects,
    required int studyHoursPerDay,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Get user's historical data
      final userData = await _getUserLearningData(userId);
      final preferences = await _getUserPreferences(userId);

      final prompt = _buildSchedulePrompt(
        subjects: subjects,
        studyHours: studyHoursPerDay,
        startDate: startDate,
        endDate: endDate,
        userData: userData,
        preferences: preferences,
      );

      if (_apiKey != null && _apiKey!.isNotEmpty) {
        try {
          return await _generateScheduleWithAI(prompt, userId);
        } catch (e) {
          Logger.error('AI schedule generation failed: $e');
          return _generateScheduleLocally(
              userData, subjects, studyHoursPerDay, startDate, endDate);
        }
      } else {
        return _generateScheduleLocally(
            userData, subjects, studyHoursPerDay, startDate, endDate);
      }
    } catch (e) {
      Logger.error('Error generating study schedule: $e');
      rethrow;
    }
  }

  // ===== Tutoring APIs =====
  Future<void> getTutoringHistory() async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final snapshot = await _firestore
          .collection('tutoring_sessions')
          .where('userId', isEqualTo: user.uid)
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      tutoringHistory
        ..clear()
        ..addAll(snapshot.docs.map((d) => TutoringSession.fromMap(d.data())));
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load tutoring history';
      Logger.error('getTutoringHistory error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> askTutoringQuestion({
    required String question,
    required String subject,
    required String difficulty,
  }) async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      notifyListeners();

      // Call OpenAI API for actual AI response
      String response;
      String explanation;
      List<String> examples;

      if (_apiKey != null &&
          _apiKey!.isNotEmpty &&
          _apiKey != 'your-api-key-here') {
        // Make actual API call to OpenAI
        final apiResponse = await http.post(
          Uri.parse('$_openaiBaseUrl/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_apiKey',
          },
          body: jsonEncode({
            'model': 'gpt-4o', // Using GPT-4o for better tutoring
            'messages': [
              {
                'role': 'system',
                'content':
                    '''You are FLAIRE AI Tutor, an expert educational assistant. 
Provide clear, structured explanations for student questions.

Your response should include:
1. Direct answer to the question
2. Step-by-step explanation
3. 2-3 practical examples

Tailor your response to:
- Subject: $subject
- Difficulty Level: $difficulty

Be encouraging, patient, and educational. Use simple language for beginner level, 
technical terms for advanced level.'''
              },
              {
                'role': 'user',
                'content': question,
              }
            ],
            'max_tokens': 1500,
            'temperature': 0.7,
          }),
        );

        if (apiResponse.statusCode == 200) {
          final data = jsonDecode(apiResponse.body);
          final aiContent = data['choices'][0]['message']['content'] as String;

          // Parse AI response (expecting structured format)
          final lines = aiContent.split('\n');
          final contentBuffer = StringBuffer();
          final explanationBuffer = StringBuffer();
          final examplesList = <String>[];

          bool inExplanation = false;
          bool inExamples = false;

          for (final line in lines) {
            final trimmed = line.trim();
            if (trimmed.toLowerCase().contains('explanation') ||
                trimmed.toLowerCase().contains('step')) {
              inExplanation = true;
              inExamples = false;
              continue;
            } else if (trimmed.toLowerCase().contains('example')) {
              inExamples = true;
              inExplanation = false;
              continue;
            }

            if (inExplanation && trimmed.isNotEmpty) {
              explanationBuffer.writeln(trimmed);
            } else if (inExamples && trimmed.isNotEmpty) {
              examplesList.add(trimmed);
            } else if (!inExplanation && !inExamples && trimmed.isNotEmpty) {
              contentBuffer.writeln(trimmed);
            }
          }

          response = contentBuffer.toString().trim().isNotEmpty
              ? contentBuffer.toString().trim()
              : aiContent.substring(
                  0, aiContent.length > 500 ? 500 : aiContent.length);

          explanation = explanationBuffer.toString().trim().isNotEmpty
              ? explanationBuffer.toString().trim()
              : 'Review the answer above and practice similar problems to reinforce your understanding.';

          examples = examplesList.isNotEmpty
              ? examplesList.take(3).toList()
              : [
                  'Try solving a similar problem on your own',
                  'Explain this concept to someone else',
                  'Look for real-world applications'
                ];
        } else {
          Logger.error('OpenAI API error: ${apiResponse.statusCode}');
          throw Exception(
              'Failed to get AI response: HTTP ${apiResponse.statusCode}. Please try again later.');
        }
      } else {
        // No API key configured - throw error
        Logger.error('OpenAI API key not configured');
        throw Exception(
            'AI tutoring is currently unavailable. Please configure your OpenAI API key in the .env file.');
      }

      final session = TutoringSession(
        id: 'ts_${DateTime.now().millisecondsSinceEpoch}',
        userId: _auth.currentUser?.uid ?? 'anonymous',
        question: question,
        response: response,
        explanation: explanation,
        examples: examples,
        subject: subject,
        difficulty: difficulty,
        isHelpful: null,
        timestamp: DateTime.now(),
      );

      tutoringHistory.add(session);

      // ✅ SOLUTION 1: Save to Firestore for persistence
      await _saveTutoringSessionToFirestore(session);

      // ✅ OFFLINE STORAGE: Save to local cache
      await _saveToLocalCache();
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to ask question: ${e.toString()}';
      Logger.error('askTutoringQuestion error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Save tutoring session to Firestore for persistence
  Future<void> _saveTutoringSessionToFirestore(TutoringSession session) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        Logger.warning('Cannot save session: User not authenticated');
        return;
      }

      await _firestore
          .collection('tutoring_sessions')
          .doc(session.id)
          .set(session.toMap());

      Logger.info('Tutoring session saved to Firestore: ${session.id}');
    } catch (e) {
      Logger.error('Failed to save tutoring session to Firestore: $e');
      // Don't throw - allow app to continue even if save fails
    }
  }

  /// Load tutoring sessions from Firestore on app start
  Future<void> loadTutoringHistory() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        Logger.warning('Cannot load sessions: User not authenticated');
        return;
      }

      isLoading = true;
      notifyListeners();

      final snapshot = await _firestore
          .collection('tutoring_sessions')
          .where('userId', isEqualTo: user.uid)
          .orderBy('timestamp', descending: true)
          .limit(100) // Load last 100 sessions
          .get();

      tutoringHistory.clear();
      for (final doc in snapshot.docs) {
        try {
          final session = TutoringSession.fromMap(doc.data());
          tutoringHistory.add(session);
        } catch (e) {
          Logger.error('Failed to parse session ${doc.id}: $e');
        }
      }

      Logger.info(
          'Loaded ${tutoringHistory.length} tutoring sessions from Firestore');

      // ✅ OFFLINE STORAGE: Also save to local cache for offline access
      await _saveToLocalCache();
    } catch (e) {
      Logger.error('Failed to load tutoring history: $e');

      // ✅ OFFLINE FALLBACK: Load from local cache if Firestore fails
      await _loadFromLocalCache();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Update session in Firestore when edited, pinned, or rated
  Future<void> updateTutoringSession(TutoringSession session) async {
    try {
      await _firestore
          .collection('tutoring_sessions')
          .doc(session.id)
          .update(session.toMap());

      // ✅ OFFLINE STORAGE: Update local cache
      await _saveToLocalCache();

      Logger.info('Tutoring session updated in Firestore: ${session.id}');
    } catch (e) {
      Logger.error('Failed to update tutoring session: $e');
    }
  }

  /// Delete session from Firestore
  Future<void> deleteTutoringSession(String sessionId) async {
    try {
      await _firestore.collection('tutoring_sessions').doc(sessionId).delete();

      // Remove from local cache
      tutoringHistory.removeWhere((s) => s.id == sessionId);

      // ✅ OFFLINE STORAGE: Update local cache
      await _saveToLocalCache();

      notifyListeners();

      Logger.info('Tutoring session deleted from Firestore: $sessionId');
    } catch (e) {
      Logger.error('Failed to delete tutoring session: $e');
    }
  }

  Future<void> rateTutoringResponse(String sessionId, bool isHelpful) async {
    try {
      final idx = tutoringHistory.indexWhere((s) => s.id == sessionId);
      if (idx != -1) {
        final updatedSession =
            tutoringHistory[idx].copyWith(isHelpful: isHelpful);
        tutoringHistory[idx] = updatedSession;

        // ✅ SOLUTION 1: Persist rating to Firestore
        await updateTutoringSession(updatedSession);

        notifyListeners();
      }
    } catch (e) {
      Logger.error('rateTutoringResponse error: $e');
    }
  }

  // ✅ SOLUTION 2: Image Generation with DALL-E (3 per day limit)
  /// Generate educational image using DALL-E 3
  /// Returns image URL or null if rate limit exceeded or generation fails
  Future<String?> generateEducationalImage({
    required String question,
    required String subject,
  }) async {
    try {
      // Check rate limit
      final canGenerate = await _checkImageGenerationLimit();
      if (!canGenerate) {
        Logger.warning('Image generation rate limit exceeded (3 per day)');
        return null;
      }

      if (_apiKey == null ||
          _apiKey!.isEmpty ||
          _apiKey == 'your-api-key-here') {
        Logger.warning('OpenAI API key not configured for image generation');
        return null;
      }

      // Generate image prompt
      final prompt = 'Create an educational illustration for: $question. '
          'Subject: $subject. Style: clean, simple, educational diagram. '
          'Use clear labels and visual hierarchy.';

      final response = await http.post(
        Uri.parse('$_openaiBaseUrl/images/generations'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'dall-e-3',
          'prompt': prompt,
          'n': 1,
          'size': '1024x1024',
          'quality': 'standard', // Use 'standard' instead of 'hd' to save costs
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final imageUrl = data['data'][0]['url'] as String;

        // Increment usage counter
        await _incrementImageGenerationCount();

        Logger.info('Successfully generated educational image');
        return imageUrl;
      } else {
        Logger.error(
            'Image generation failed: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      Logger.error('Image generation error: $e');
      return null;
    }
  }

  /// Check if user can generate more images today (3 per day limit)
  Future<bool> _checkImageGenerationLimit() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toString().substring(0, 10); // YYYY-MM-DD
      final storedDate = prefs.getString(_imageDateKey);

      // If date changed, reset counter
      if (storedDate != today) {
        await prefs.setString(_imageDateKey, today);
        await prefs.setInt(_imageCountKey, 0);
        return true;
      }

      final count = prefs.getInt(_imageCountKey) ?? 0;
      return count < _maxImagesPerDay;
    } catch (e) {
      Logger.error('Failed to check image generation limit: $e');
      return true; // Allow on error
    }
  }

  /// Increment image generation counter
  Future<void> _incrementImageGenerationCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = prefs.getInt(_imageCountKey) ?? 0;
      await prefs.setInt(_imageCountKey, count + 1);
      Logger.info('Image generation count: ${count + 1}/$_maxImagesPerDay');
    } catch (e) {
      Logger.error('Failed to increment image generation count: $e');
    }
  }

  /// Get remaining image generations for today
  Future<int> getRemainingImageGenerations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toString().substring(0, 10);
      final storedDate = prefs.getString(_imageDateKey);

      // If date changed, reset
      if (storedDate != today) {
        return _maxImagesPerDay;
      }

      final count = prefs.getInt(_imageCountKey) ?? 0;
      return _maxImagesPerDay - count;
    } catch (e) {
      Logger.error('Failed to get remaining image generations: $e');
      return 0;
    }
  }

  // ✅ SOLUTION 3: Rate Limit Persistence with SharedPreferences
  /// Save rate limit data to SharedPreferences
  Future<void> saveRateLimitData({
    required int questionCount,
    required DateTime? hourStart,
    required DateTime? lastQuestionTime,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_questionCountKey, questionCount);

      if (hourStart != null) {
        await prefs.setString(
            _questionHourStartKey, hourStart.toIso8601String());
      } else {
        await prefs.remove(_questionHourStartKey);
      }

      if (lastQuestionTime != null) {
        await prefs.setString(
            _lastQuestionTimeKey, lastQuestionTime.toIso8601String());
      } else {
        await prefs.remove(_lastQuestionTimeKey);
      }

      Logger.info('Rate limit data saved to SharedPreferences');
    } catch (e) {
      Logger.error('Failed to save rate limit data: $e');
    }
  }

  /// Load rate limit data from SharedPreferences
  Future<Map<String, dynamic>> loadRateLimitData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final questionCount = prefs.getInt(_questionCountKey) ?? 0;
      final hourStartStr = prefs.getString(_questionHourStartKey);
      final lastQuestionTimeStr = prefs.getString(_lastQuestionTimeKey);

      DateTime? hourStart;
      if (hourStartStr != null) {
        try {
          hourStart = DateTime.parse(hourStartStr);
        } catch (e) {
          Logger.warning('Failed to parse hour start time: $e');
        }
      }

      DateTime? lastQuestionTime;
      if (lastQuestionTimeStr != null) {
        try {
          lastQuestionTime = DateTime.parse(lastQuestionTimeStr);
        } catch (e) {
          Logger.warning('Failed to parse last question time: $e');
        }
      }

      Logger.info('Rate limit data loaded: count=$questionCount');

      return {
        'questionCount': questionCount,
        'hourStart': hourStart,
        'lastQuestionTime': lastQuestionTime,
      };
    } catch (e) {
      Logger.error('Failed to load rate limit data: $e');
      return {
        'questionCount': 0,
        'hourStart': null,
        'lastQuestionTime': null,
      };
    }
  }

  // ✅ SOLUTION 4: Offline Mode with Cached Responses
  /// Get cached tutoring sessions for offline mode
  List<TutoringSession> getCachedSessions() {
    return tutoringHistory.toList();
  }

  /// Check if offline mode is available (has cached sessions)
  bool get hasOfflineContent => tutoringHistory.isNotEmpty;

  /// Get offline message
  String get offlineMessage {
    if (tutoringHistory.isEmpty) {
      return 'No cached sessions available. Please connect to the internet to ask questions.';
    }
    return 'You\'re offline. Showing ${tutoringHistory.length} cached sessions. '
        'Connect to the internet to ask new questions.';
  }

  // ✅ OFFLINE STORAGE: Local cache methods for fully offline access
  /// Save all tutoring sessions to local SharedPreferences cache
  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Convert sessions to JSON
      final sessionsJson = tutoringHistory.map((session) {
        final map = session.toMap();
        // Convert Timestamp to ISO string for JSON serialization
        if (map['timestamp'] is Timestamp) {
          map['timestamp'] =
              (map['timestamp'] as Timestamp).toDate().toIso8601String();
        }
        return map;
      }).toList();

      // Save to SharedPreferences
      await prefs.setString(_offlineCacheKey, jsonEncode(sessionsJson));
      await prefs.setString(_lastSyncTimeKey, DateTime.now().toIso8601String());

      Logger.info('Saved ${tutoringHistory.length} sessions to offline cache');
    } catch (e) {
      Logger.error('Failed to save to local cache: $e');
    }
  }

  /// Load tutoring sessions from local SharedPreferences cache
  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(_offlineCacheKey);

      if (cachedData == null) {
        Logger.info('No offline cache available');
        return;
      }

      final List<dynamic> sessionsJson = jsonDecode(cachedData);
      tutoringHistory.clear();

      for (final sessionMap in sessionsJson) {
        try {
          // Convert ISO string back to DateTime
          if (sessionMap['timestamp'] is String) {
            sessionMap['timestamp'] = DateTime.parse(sessionMap['timestamp']);
          }
          final session = TutoringSession.fromMap(sessionMap);
          tutoringHistory.add(session);
        } catch (e) {
          Logger.error('Failed to parse cached session: $e');
        }
      }

      final lastSync = prefs.getString(_lastSyncTimeKey);
      Logger.info(
          'Loaded ${tutoringHistory.length} sessions from offline cache (last sync: $lastSync)');

      notifyListeners();
    } catch (e) {
      Logger.error('Failed to load from local cache: $e');
    }
  }

  /// Get last sync time for offline cache
  Future<DateTime?> getLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSyncStr = prefs.getString(_lastSyncTimeKey);
      if (lastSyncStr != null) {
        return DateTime.parse(lastSyncStr);
      }
    } catch (e) {
      Logger.error('Failed to get last sync time: $e');
    }
    return null;
  }

  /// Check if offline cache exists
  Future<bool> hasOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_offlineCacheKey);
    } catch (e) {
      Logger.error('Failed to check offline cache: $e');
      return false;
    }
  }

  /// Clear offline cache
  Future<void> clearOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_offlineCacheKey);
      await prefs.remove(_lastSyncTimeKey);
      Logger.info('Offline cache cleared');
    } catch (e) {
      Logger.error('Failed to clear offline cache: $e');
    }
  }

  /// Force sync: Load from Firestore and update local cache
  Future<void> syncTutoringHistory() async {
    try {
      await loadTutoringHistory(); // This will load from Firestore and auto-save to cache
      Logger.info('Tutoring history synced successfully');
    } catch (e) {
      Logger.error('Failed to sync tutoring history: $e');
      throw Exception('Failed to sync: ${e.toString()}');
    }
  }

  // ===== Learning Paths APIs =====
  Future<void> getLearningPaths() async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final snapshot = await _firestore
          .collection('learning_paths')
          .where('userId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .limit(100)
          .get();

      learningPaths
        ..clear()
        ..addAll(snapshot.docs.map((d) => LearningPath.fromFirestore(d)));
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load learning paths';
      Logger.error('getLearningPaths error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> generatePersonalizedPath() async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Basic defaults; could be parameterized by UI later
      final path = await generatePersonalizedLearningPath(
        userId: user.uid,
        subject: 'General',
        currentLevel: 'intermediate',
      );

      // Persist and update local cache
      await _firestore
          .collection('learning_paths')
          .doc(path.id)
          .set(path.toFirestore());

      learningPaths.insert(0, path);
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to generate learning path';
      Logger.error('generatePersonalizedPath error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Generate personalized learning path based on performance
  Future<LearningPath> generatePersonalizedLearningPath({
    required String userId,
    required String subject,
    required String currentLevel,
  }) async {
    try {
      final performanceData = await _getUserPerformanceData(userId, subject);
      final learningStyle = await detectLearningStyle(userId);

      final prompt = _buildLearningPathPrompt(
        subject: subject,
        currentLevel: currentLevel,
        performanceData: performanceData,
        learningStyle: learningStyle,
      );

      if (_apiKey != null && _apiKey!.isNotEmpty) {
        try {
          return await _generateLearningPathWithAI(prompt, userId, subject);
        } catch (e) {
          Logger.error('AI learning path generation failed: $e');
          return _generateLearningPathLocally(
              performanceData, subject, currentLevel);
        }
      } else {
        return _generateLearningPathLocally(
            performanceData, subject, currentLevel);
      }
    } catch (e) {
      Logger.error('Error generating learning path: $e');
      rethrow;
    }
  }

  /// AI-powered content summarization
  Future<String> summarizeContent({
    required String content,
    required String summaryType, // 'brief', 'detailed', 'key_points'
    required String subject,
  }) async {
    try {
      final prompt = _buildSummarizationPrompt(content, summaryType, subject);

      if (_apiKey != null && _apiKey!.isNotEmpty) {
        try {
          return await _summarizeWithAI(prompt);
        } catch (e) {
          Logger.error('AI summarization failed: $e');
          return _summarizeLocally(content, summaryType);
        }
      } else {
        return _summarizeLocally(content, summaryType);
      }
    } catch (e) {
      Logger.error('Error summarizing content: $e');
      rethrow;
    }
  }

  /// AI-powered note generation
  Future<SmartNotes> generateSmartNotes({
    required String content,
    required String subject,
    required String noteType, // 'outline', 'detailed', 'mind_map'
  }) async {
    try {
      final prompt = _buildNoteGenerationPrompt(content, subject, noteType);

      if (_apiKey != null && _apiKey!.isNotEmpty) {
        try {
          return await _generateNotesWithAI(prompt, subject);
        } catch (e) {
          Logger.error('AI note generation failed: $e');
          return _generateNotesLocally(content, subject, noteType);
        }
      } else {
        return _generateNotesLocally(content, subject, noteType);
      }
    } catch (e) {
      Logger.error('Error generating smart notes: $e');
      rethrow;
    }
  }

  /// Detect user's learning style
  Future<LearningStyle> detectLearningStyle(String userId) async {
    try {
      final userData = await _getUserLearningData(userId);
      final performanceData = await _getUserPerformanceData(userId, 'all');

      // Analyze patterns to determine learning style
      final visualScore =
          _calculateVisualLearningScore(userData, performanceData);
      final auditoryScore =
          _calculateAuditoryLearningScore(userData, performanceData);
      final kinestheticScore =
          _calculateKinestheticLearningScore(userData, performanceData);
      final readingScore =
          _calculateReadingLearningScore(userData, performanceData);

      final scores = {
        'visual': visualScore,
        'auditory': auditoryScore,
        'kinesthetic': kinestheticScore,
        'reading': readingScore,
      };

      final dominantStyle =
          scores.entries.reduce((a, b) => a.value > b.value ? a : b).key;
      final confidence =
          scores[dominantStyle]! / scores.values.reduce((a, b) => a + b);

      return LearningStyle(
        dominantStyle: dominantStyle,
        confidence: confidence,
        scores: scores,
        recommendations: _getLearningStyleRecommendations(dominantStyle),
      );
    } catch (e) {
      Logger.error('Error detecting learning style: $e');
      return LearningStyle(
        dominantStyle: 'mixed',
        confidence: 0.5,
        scores: {
          'visual': 0.25,
          'auditory': 0.25,
          'kinesthetic': 0.25,
          'reading': 0.25
        },
        recommendations: [],
      );
    }
  }

  /// Generate study recommendations based on performance
  Future<List<StudyRecommendation>> generateStudyRecommendations({
    required String userId,
    required String subject,
  }) async {
    try {
      final performanceData = await _getUserPerformanceData(userId, subject);
      final learningStyle = await detectLearningStyle(userId);
      // final recentActivity = await _getRecentActivity(userId, subject); // Not used currently

      final recommendations = <StudyRecommendation>[];

      // Performance-based recommendations
      if (performanceData.weakAreas.isNotEmpty) {
        recommendations.add(StudyRecommendation(
          type: 'focus_area',
          title: 'Focus on Weak Areas',
          description:
              'Spend extra time on: ${performanceData.weakAreas.join(', ')}',
          priority: 'high',
          estimatedTime: 30,
          resources: _getResourcesForAreas(performanceData.weakAreas),
        ));
      }

      // Learning style recommendations
      recommendations.addAll(
          _getLearningStyleRecommendations(learningStyle.dominantStyle)
              .map((rec) => StudyRecommendation(
                    type: 'learning_style',
                    title: rec['title']!,
                    description: rec['description']!,
                    priority: 'medium',
                    estimatedTime: rec['time']!,
                    resources: rec['resources']!,
                  )));

      // Spaced repetition recommendations
      if (performanceData.reviewItems.isNotEmpty) {
        recommendations.add(StudyRecommendation(
          type: 'spaced_repetition',
          title: 'Review Previous Material',
          description:
              'Review ${performanceData.reviewItems.length} items for better retention',
          priority: 'medium',
          estimatedTime: 20,
          resources: performanceData.reviewItems,
        ));
      }

      return recommendations;
    } catch (e) {
      Logger.error('Error generating study recommendations: $e');
      return [];
    }
  }

  // Private helper methods
  Future<Map<String, dynamic>> _getUserLearningData(String userId) async {
    try {
      final doc =
          await _firestore.collection('user_learning_data').doc(userId).get();
      return doc.data() ?? {};
    } catch (e) {
      Logger.error('Error getting user learning data: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> _getUserPreferences(String userId) async {
    try {
      final doc =
          await _firestore.collection('user_preferences').doc(userId).get();
      return doc.data() ?? {};
    } catch (e) {
      Logger.error('Error getting user preferences: $e');
      return {};
    }
  }

  Future<PerformanceData> _getUserPerformanceData(
      String userId, String subject) async {
    try {
      final query = _firestore
          .collection('user_performance')
          .where('userId', isEqualTo: userId)
          .where('subject', isEqualTo: subject)
          .orderBy('timestamp', descending: true)
          .limit(100);

      final snapshot = await query.get();
      final performances = snapshot.docs.map((doc) => doc.data()).toList();

      return PerformanceData.fromFirestore(performances);
    } catch (e) {
      Logger.error('Error getting user performance data: $e');
      return PerformanceData.empty();
    }
  }

  // Recent activity helper removed for now (unused)

  // AI API calls
  Future<StudySchedule> _generateScheduleWithAI(
      String prompt, String userId) async {
    final response = await http.post(
      Uri.parse('$_openaiBaseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-4',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert educational planner. Create personalized study schedules based on user data and preferences.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': 2000,
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      return StudySchedule.fromAIResponse(content, userId);
    } else {
      throw Exception('AI API error: ${response.statusCode}');
    }
  }

  Future<LearningPath> _generateLearningPathWithAI(
      String prompt, String userId, String subject) async {
    final response = await http.post(
      Uri.parse('$_openaiBaseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-4',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert educational path designer. Create personalized learning paths based on user performance and learning style.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': 2000,
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      return LearningPath.fromAIResponse(content, userId, subject);
    } else {
      throw Exception('AI API error: ${response.statusCode}');
    }
  }

  Future<String> _summarizeWithAI(String prompt) async {
    final response = await http.post(
      Uri.parse('$_openaiBaseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-3.5-turbo',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert content summarizer. Create clear, concise summaries of educational content.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': 1000,
        'temperature': 0.5,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'];
    } else {
      throw Exception('AI API error: ${response.statusCode}');
    }
  }

  Future<SmartNotes> _generateNotesWithAI(String prompt, String subject) async {
    final response = await http.post(
      Uri.parse('$_openaiBaseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-4',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an expert note-taking assistant. Create well-structured, comprehensive notes from educational content.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'max_tokens': 2000,
        'temperature': 0.6,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      return SmartNotes.fromAIResponse(content, subject);
    } else {
      throw Exception('AI API error: ${response.statusCode}');
    }
  }

  // Local fallback methods
  StudySchedule _generateScheduleLocally(
    Map<String, dynamic> userData,
    List<String> subjects,
    int studyHours,
    DateTime startDate,
    DateTime endDate,
  ) {
    // Implement local schedule generation logic
    return StudySchedule.generateLocal(
        userData, subjects, studyHours, startDate, endDate);
  }

  LearningPath _generateLearningPathLocally(
    PerformanceData performanceData,
    String subject,
    String currentLevel,
  ) {
    // Implement local learning path generation logic
    return LearningPath.generateLocal(performanceData, subject, currentLevel);
  }

  String _summarizeLocally(String content, String summaryType) {
    // Implement local summarization logic
    final sentences = content.split('.');
    final keySentences = sentences.take(3).join('. ');
    return keySentences;
  }

  SmartNotes _generateNotesLocally(
      String content, String subject, String noteType) {
    // Implement local note generation logic
    return SmartNotes.generateLocal(content, subject, noteType);
  }

  // ===== Study Schedule APIs =====
  Future<void> getStudySchedule() async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      notifyListeners();

      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: user.uid)
          .orderBy('startTime', descending: false)
          .limit(200)
          .get();

      studySchedule
        ..clear()
        ..addAll(snapshot.docs.map((d) {
          final data = d.data();
          final map = {
            ...data,
            'id': d.id,
          };
          return StudySession.fromMap(map);
        }));
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load study schedule';
      Logger.error('getStudySchedule error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createStudySession({
    required String subject,
    required String topic,
    required int duration,
    required String preferredTime,
    required DateTime date,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final timeOfDay = () {
        switch (preferredTime) {
          case 'morning':
            return {'hour': 9, 'minute': 0};
          case 'afternoon':
            return {'hour': 14, 'minute': 0};
          case 'evening':
            return {'hour': 18, 'minute': 0};
          case 'night':
            return {'hour': 21, 'minute': 0};
          default:
            return {'hour': 9, 'minute': 0};
        }
      }();

      final startDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        timeOfDay['hour'] as int,
        timeOfDay['minute'] as int,
      );
      final endDateTime = startDateTime.add(Duration(minutes: duration));

      final session = StudySession(
        id: 'session_${DateTime.now().millisecondsSinceEpoch}',
        subject: subject,
        startTime: startDateTime,
        endTime: endDateTime,
        type: 'study',
        priority: 'medium',
        estimatedDuration: duration,
        resources: const <String>[],
        notes: topic,
      );

      final data = session.toMap()
        ..addAll({
          'userId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

      await _firestore.collection('study_sessions').add(data);

      // Optionally refresh local cache
      studySchedule.add(session);
      notifyListeners();
    } catch (e) {
      Logger.error('createStudySession error: $e');
      rethrow;
    }
  }

  // Learning style calculation methods
  double _calculateVisualLearningScore(
      Map<String, dynamic> userData, PerformanceData performanceData) {
    // Analyze visual learning indicators
    final visualActivities = performanceData.activities
        .where((a) =>
            a['type'] == 'flashcard' ||
            a['type'] == 'diagram' ||
            a['type'] == 'chart')
        .length;
    return visualActivities / performanceData.activities.length;
  }

  double _calculateAuditoryLearningScore(
      Map<String, dynamic> userData, PerformanceData performanceData) {
    // Analyze auditory learning indicators
    final auditoryActivities = performanceData.activities
        .where((a) =>
            a['type'] == 'audio' ||
            a['type'] == 'podcast' ||
            a['type'] == 'lecture')
        .length;
    return auditoryActivities / performanceData.activities.length;
  }

  double _calculateKinestheticLearningScore(
      Map<String, dynamic> userData, PerformanceData performanceData) {
    // Analyze kinesthetic learning indicators
    final kinestheticActivities = performanceData.activities
        .where((a) =>
            a['type'] == 'practice' ||
            a['type'] == 'simulation' ||
            a['type'] == 'hands_on')
        .length;
    return kinestheticActivities / performanceData.activities.length;
  }

  double _calculateReadingLearningScore(
      Map<String, dynamic> userData, PerformanceData performanceData) {
    // Analyze reading learning indicators
    final readingActivities = performanceData.activities
        .where((a) =>
            a['type'] == 'reading' ||
            a['type'] == 'text' ||
            a['type'] == 'article')
        .length;
    return readingActivities / performanceData.activities.length;
  }

  List<Map<String, dynamic>> _getLearningStyleRecommendations(String style) {
    switch (style) {
      case 'visual':
        return [
          {
            'title': 'Use Visual Aids',
            'description': 'Create mind maps, diagrams, and visual summaries',
            'time': 25,
            'resources': [
              'mind_mapping_tool',
              'diagram_creator',
              'visual_flashcards'
            ],
          },
          {
            'title': 'Color-Code Notes',
            'description':
                'Use different colors for different topics and concepts',
            'time': 15,
            'resources': ['color_coding_guide', 'highlighting_tools'],
          },
        ];
      case 'auditory':
        return [
          {
            'title': 'Listen to Audio Content',
            'description':
                'Convert text to speech and listen to study materials',
            'time': 30,
            'resources': [
              'text_to_speech',
              'audio_notes',
              'podcast_recommendations'
            ],
          },
          {
            'title': 'Study Groups',
            'description': 'Join study groups and discuss topics aloud',
            'time': 45,
            'resources': ['study_group_finder', 'discussion_guides'],
          },
        ];
      case 'kinesthetic':
        return [
          {
            'title': 'Hands-On Practice',
            'description': 'Engage in practical exercises and simulations',
            'time': 40,
            'resources': [
              'practice_exercises',
              'simulations',
              'interactive_tools'
            ],
          },
          {
            'title': 'Movement-Based Learning',
            'description': 'Study while walking or use physical activities',
            'time': 20,
            'resources': ['walking_study_guide', 'movement_techniques'],
          },
        ];
      case 'reading':
        return [
          {
            'title': 'Detailed Reading',
            'description':
                'Read comprehensive materials and take detailed notes',
            'time': 35,
            'resources': ['reading_guides', 'note_taking_templates'],
          },
          {
            'title': 'Written Practice',
            'description': 'Write summaries and practice essays',
            'time': 30,
            'resources': ['writing_templates', 'essay_guides'],
          },
        ];
      default:
        return [
          {
            'title': 'Mixed Learning Approach',
            'description':
                'Combine different learning methods for optimal results',
            'time': 30,
            'resources': ['mixed_method_guide', 'adaptive_tools'],
          },
        ];
    }
  }

  // Prompt building methods
  String _buildSchedulePrompt({
    required List<String> subjects,
    required int studyHours,
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> preferences,
  }) {
    return '''
Create a personalized study schedule for the following requirements:

Subjects: ${subjects.join(', ')}
Study hours per day: $studyHours
Start date: ${startDate.toIso8601String()}
End date: ${endDate.toIso8601String()}

User data:
- Preferred study times: ${preferences['preferred_times'] ?? 'flexible'}
- Learning style: ${userData['learning_style'] ?? 'mixed'}
- Performance patterns: ${userData['performance_patterns'] ?? 'consistent'}
- Available days: ${preferences['available_days'] ?? 'all days'}

Please create a detailed schedule that:
1. Optimizes study times based on user preferences
2. Balances subjects appropriately
3. Includes breaks and review sessions
4. Considers the user's learning style
5. Provides flexibility for adjustments

Format the response as a structured study schedule with daily plans.
''';
  }

  String _buildLearningPathPrompt({
    required String subject,
    required String currentLevel,
    required PerformanceData performanceData,
    required LearningStyle learningStyle,
  }) {
    return '''
Create a personalized learning path for:

Subject: $subject
Current level: $currentLevel
Learning style: ${learningStyle.dominantStyle}
Performance data:
- Strengths: ${performanceData.strengths.join(', ')}
- Weak areas: ${performanceData.weakAreas.join(', ')}
- Average score: ${performanceData.averageScore}
- Study time: ${performanceData.totalStudyTime} hours

Please create a learning path that:
1. Builds on current strengths
2. Addresses weak areas systematically
3. Matches the user's learning style
4. Provides clear progression milestones
5. Includes practice and assessment opportunities

Format the response as a structured learning path with modules, topics, and estimated completion times.
''';
  }

  String _buildSummarizationPrompt(
      String content, String summaryType, String subject) {
    return '''
Summarize the following $subject content as a $summaryType summary:

Content:
$content

Please provide a $summaryType summary that:
1. Captures the main ideas and key points
2. Is appropriate for the $summaryType format
3. Maintains accuracy to the original content
4. Is clear and easy to understand
5. Highlights important concepts for study purposes
''';
  }

  String _buildNoteGenerationPrompt(
      String content, String subject, String noteType) {
    return '''
Generate $noteType notes for the following $subject content:

Content:
$content

Please create $noteType notes that:
1. Organize information logically
2. Highlight key concepts and definitions
3. Include examples and explanations
4. Are suitable for review and study
5. Follow best practices for $noteType note-taking

Format the response as structured notes with clear headings and bullet points.
''';
  }

  List<String> _getResourcesForAreas(List<String> weakAreas) {
    // Return relevant resources for weak areas
    return weakAreas.map((area) => '${area}_practice_materials').toList();
  }

  // Study Session Management Methods
  Future<void> startStudySession(String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('study_sessions').doc(sessionId).update({
        'status': 'in_progress',
        'startedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Study session started: $sessionId');
    } catch (e) {
      Logger.error('Error starting study session: $e');
      rethrow;
    }
  }

  Future<void> pauseStudySession(String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('study_sessions').doc(sessionId).update({
        'status': 'paused',
        'pausedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Study session paused: $sessionId');
    } catch (e) {
      Logger.error('Error pausing study session: $e');
      rethrow;
    }
  }

  Future<void> rescheduleStudySession(
      String sessionId, DateTime newDateTime) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('study_sessions').doc(sessionId).update({
        'startTime': newDateTime,
        'endTime': newDateTime
            .add(const Duration(hours: 1)), // Default 1 hour duration
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Study session rescheduled: $sessionId');
    } catch (e) {
      Logger.error('Error rescheduling study session: $e');
      rethrow;
    }
  }

  Future<void> repeatStudySession(String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get original session
      final sessionDoc =
          await _firestore.collection('study_sessions').doc(sessionId).get();
      if (!sessionDoc.exists) throw Exception('Session not found');

      final sessionData = sessionDoc.data()!;

      // Create new session based on original
      final newSessionData = {
        ...sessionData,
        'id': null, // Let Firestore generate new ID
        'status': 'scheduled',
        'startTime': DateTime.now().add(const Duration(days: 1)),
        'endTime': DateTime.now().add(const Duration(days: 1, hours: 1)),
        'progress': 0,
        'startedAt': null,
        'pausedAt': null,
        'completedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('study_sessions').add(newSessionData);

      Logger.info('Study session repeated: $sessionId');
    } catch (e) {
      Logger.error('Error repeating study session: $e');
      rethrow;
    }
  }

  Future<void> duplicateStudySession(String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get original session
      final sessionDoc =
          await _firestore.collection('study_sessions').doc(sessionId).get();
      if (!sessionDoc.exists) throw Exception('Session not found');

      final sessionData = sessionDoc.data()!;

      // Create duplicate session
      final duplicateSessionData = {
        ...sessionData,
        'id': null, // Let Firestore generate new ID
        'title': '${sessionData['title']} (Copy)',
        'status': 'scheduled',
        'startTime': DateTime.now().add(const Duration(days: 1)),
        'endTime': DateTime.now().add(const Duration(days: 1, hours: 1)),
        'progress': 0,
        'startedAt': null,
        'pausedAt': null,
        'completedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('study_sessions').add(duplicateSessionData);

      Logger.info('Study session duplicated: $sessionId');
    } catch (e) {
      Logger.error('Error duplicating study session: $e');
      rethrow;
    }
  }

  Future<void> deleteStudySession(String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('study_sessions').doc(sessionId).delete();

      Logger.info('Study session deleted: $sessionId');
    } catch (e) {
      Logger.error('Error deleting study session: $e');
      rethrow;
    }
  }

  Future<void> saveSessionReview({
    required String sessionId,
    required int rating,
    required String notes,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('session_reviews').add({
        'sessionId': sessionId,
        'userId': user.uid,
        'rating': rating,
        'notes': notes,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Session review saved: $sessionId');
    } catch (e) {
      Logger.error('Error saving session review: $e');
      rethrow;
    }
  }

  // Learning Path Management Methods
  Future<void> startLearningPath(String pathId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('learning_paths').doc(pathId).update({
        'status': 'in_progress',
        'startedAt': FieldValue.serverTimestamp(),
        'currentModuleIndex': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Learning path started: $pathId');
    } catch (e) {
      Logger.error('Error starting learning path: $e');
      rethrow;
    }
  }

  Future<void> pauseLearningPath(String pathId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('learning_paths').doc(pathId).update({
        'status': 'paused',
        'pausedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Learning path paused: $pathId');
    } catch (e) {
      Logger.error('Error pausing learning path: $e');
      rethrow;
    }
  }

  Future<void> restartLearningPath(String pathId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('learning_paths').doc(pathId).update({
        'status': 'in_progress',
        'progress': 0,
        'currentModuleIndex': 0,
        'completedModules': 0,
        'inProgressModules': 0,
        'remainingModules': 0,
        'startedAt': FieldValue.serverTimestamp(),
        'pausedAt': null,
        'completedAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Learning path restarted: $pathId');
    } catch (e) {
      Logger.error('Error restarting learning path: $e');
      rethrow;
    }
  }

  Future<void> duplicateLearningPath(String pathId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get original path
      final pathDoc =
          await _firestore.collection('learning_paths').doc(pathId).get();
      if (!pathDoc.exists) throw Exception('Learning path not found');

      final pathData = pathDoc.data()!;

      // Create duplicate path
      final duplicatePathData = {
        ...pathData,
        'id': null, // Let Firestore generate new ID
        'title': '${pathData['title']} (Copy)',
        'status': 'not_started',
        'progress': 0,
        'currentModuleIndex': 0,
        'completedModules': 0,
        'inProgressModules': 0,
        'remainingModules': 0,
        'startedAt': null,
        'pausedAt': null,
        'completedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('learning_paths').add(duplicatePathData);

      Logger.info('Learning path duplicated: $pathId');
    } catch (e) {
      Logger.error('Error duplicating learning path: $e');
      rethrow;
    }
  }

  Future<void> deleteLearningPath(String pathId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('learning_paths').doc(pathId).delete();

      Logger.info('Learning path deleted: $pathId');
    } catch (e) {
      Logger.error('Error deleting learning path: $e');
      rethrow;
    }
  }

  Future<void> savePathReview({
    required String pathId,
    required int rating,
    required String notes,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore.collection('path_reviews').add({
        'pathId': pathId,
        'userId': user.uid,
        'rating': rating,
        'notes': notes,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Path review saved: $pathId');
    } catch (e) {
      Logger.error('Error saving path review: $e');
      rethrow;
    }
  }

  /// Mark a specific module as complete within a learning path
  Future<void> markModuleComplete(String pathId, String moduleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get the learning path
      final pathDoc =
          await _firestore.collection('learning_paths').doc(pathId).get();

      if (!pathDoc.exists) {
        throw Exception('Learning path not found');
      }

      final pathData = pathDoc.data() as Map<String, dynamic>;
      final modules =
          List<Map<String, dynamic>>.from(pathData['modules'] ?? []);

      // Find and update the module
      bool moduleFound = false;
      for (var i = 0; i < modules.length; i++) {
        if (modules[i]['id'] == moduleId) {
          modules[i]['completed'] = true;
          modules[i]['completedAt'] = FieldValue.serverTimestamp();
          moduleFound = true;
          break;
        }
      }

      if (!moduleFound) {
        throw Exception('Module not found in learning path');
      }

      // Calculate new progress
      final completedCount =
          modules.where((m) => m['completed'] == true).length;
      final progress = (completedCount / modules.length * 100).round();

      // Update the learning path
      await _firestore.collection('learning_paths').doc(pathId).update({
        'modules': modules,
        'progress': progress,
        'completedModules': completedCount,
        'inProgressModules':
            modules.where((m) => m['completed'] == false).length,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // If all modules completed, mark path as completed
      if (completedCount == modules.length) {
        await _firestore.collection('learning_paths').doc(pathId).update({
          'status': 'completed',
          'completedAt': FieldValue.serverTimestamp(),
        });
      }

      Logger.info('Module marked as complete: $moduleId in path $pathId');
    } catch (e) {
      Logger.error('Error marking module complete: $e');
      rethrow;
    }
  }

  /// Mark a specific module as incomplete within a learning path
  Future<void> markModuleIncomplete(String pathId, String moduleId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get the learning path
      final pathDoc =
          await _firestore.collection('learning_paths').doc(pathId).get();

      if (!pathDoc.exists) {
        throw Exception('Learning path not found');
      }

      final pathData = pathDoc.data() as Map<String, dynamic>;
      final modules =
          List<Map<String, dynamic>>.from(pathData['modules'] ?? []);

      // Find and update the module
      bool moduleFound = false;
      for (var i = 0; i < modules.length; i++) {
        if (modules[i]['id'] == moduleId) {
          modules[i]['completed'] = false;
          modules[i]['completedAt'] = null;
          moduleFound = true;
          break;
        }
      }

      if (!moduleFound) {
        throw Exception('Module not found in learning path');
      }

      // Calculate new progress
      final completedCount =
          modules.where((m) => m['completed'] == true).length;
      final progress = (completedCount / modules.length * 100).round();

      // Update the learning path
      await _firestore.collection('learning_paths').doc(pathId).update({
        'modules': modules,
        'progress': progress,
        'completedModules': completedCount,
        'inProgressModules':
            modules.where((m) => m['completed'] == false).length,
        'status': 'in_progress', // Always set back to in progress
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Module marked as incomplete: $moduleId in path $pathId');
    } catch (e) {
      Logger.error('Error marking module incomplete: $e');
      rethrow;
    }
  }

  /// Save user notes for a specific module
  Future<void> saveModuleNotes({
    required String pathId,
    required String moduleId,
    required String notes,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Save or update notes in module_notes subcollection
      await _firestore
          .collection('learning_paths')
          .doc(pathId)
          .collection('module_notes')
          .doc(moduleId)
          .set({
        'userId': user.uid,
        'moduleId': moduleId,
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)); // Merge to update if exists

      Logger.info('Module notes saved: $moduleId in path $pathId');
    } catch (e) {
      Logger.error('Error saving module notes: $e');
      rethrow;
    }
  }

  /// Load user notes for a specific module
  Future<String?> loadModuleNotes({
    required String pathId,
    required String moduleId,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final notesDoc = await _firestore
          .collection('learning_paths')
          .doc(pathId)
          .collection('module_notes')
          .doc(moduleId)
          .get();

      if (notesDoc.exists) {
        final data = notesDoc.data() as Map<String, dynamic>;
        return data['notes'] as String?;
      }

      return null;
    } catch (e) {
      Logger.error('Error loading module notes: $e');
      return null;
    }
  }
}
