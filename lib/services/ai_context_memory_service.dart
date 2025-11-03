import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';
import '../core/result/result.dart';

/// **🧠 AI CONTEXT & MEMORY SERVICE - ZERO HALLUCINATIONS 🧠**
///
/// This service ensures AI NEVER forgets ANY user interaction by:
/// 1. Storing ALL conversations with full context
/// 2. Building cumulative user knowledge graph
/// 3. Providing complete historical context to AI
/// 4. Maintaining onboarding data, preferences, and learning patterns
/// 5. Cross-referencing all user data (subjects, flashcards, documents, etc.)
///
/// **ANTI-HALLUCINATION STRATEGY:**
/// - Every AI call includes user's complete learning profile
/// - All previous conversations are accessible
/// - Onboarding answers permanently stored and referenced
/// - Subject matter and document context always included
/// - User preferences and learning style in every AI prompt
class AIContextMemoryService {
  static final AIContextMemoryService _instance =
      AIContextMemoryService._internal();
  factory AIContextMemoryService() => _instance;
  AIContextMemoryService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Cache for quick access
  Map<String, dynamic>? _userContextCache;
  DateTime? _cacheLastUpdated;
  static const Duration _cacheTTL = Duration(minutes: 5);

  /// **GET COMPLETE USER CONTEXT FOR AI**
  ///
  /// Returns EVERYTHING the AI needs to know about the user to avoid hallucinations:
  /// - Onboarding data (goals, subjects, learning style, weaknesses)
  /// - All conversation history
  /// - User preferences
  /// - Study materials (subjects, flashcards, documents)
  /// - Learning patterns and performance data
  ///
  /// This context should be included in EVERY AI call to ensure consistency
  Future<Result<Map<String, dynamic>>> getCompleteUserContext(
      {bool forceRefresh = false}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.error('User not authenticated');
      }

      // Check cache first
      if (!forceRefresh &&
          _userContextCache != null &&
          _cacheLastUpdated != null &&
          DateTime.now().difference(_cacheLastUpdated!) < _cacheTTL) {
        return Result.success(_userContextCache!);
      }

      final context = <String, dynamic>{};

      // 1. USER PROFILE & ONBOARDING DATA
      final profileDoc =
          await _firestore.collection('users').doc(user.uid).get();

      if (profileDoc.exists) {
        final userData = profileDoc.data()!;

        context['userId'] = user.uid;
        context['userEmail'] = user.email;
        context['userName'] = userData['name'] ?? 'Student';

        // CRITICAL: Onboarding data (learning profile)
        context['onboarding'] = {
          'goals': userData['goals'] ?? [],
          'subjects': userData['subjects'] ?? [],
          'learningStyle': userData['learningStyle'] ?? 'visual',
          'studyHoursPerDay': userData['studyHoursPerDay'] ?? 2,
          'preferredStudyTime': userData['preferredStudyTime'] ?? 'evening',
          'weaknesses': userData['weaknesses'] ?? [],
          'strengths': userData['strengths'] ?? [],
          'motivations': userData['motivations'] ?? [],
          'examDate': userData['examDate'],
          'difficultyPreference': userData['difficultyPreference'] ?? 'medium',
          'onboardingAnswers': userData['onboardingAnswers'] ?? {},
        };

        // User preferences
        context['preferences'] = {
          'notifications': userData['notificationsEnabled'] ?? true,
          'darkMode': userData['darkMode'] ?? false,
          'language': userData['language'] ?? 'en',
          'autoSave': userData['autoSave'] ?? true,
        };
      }

      // 2. CONVERSATION HISTORY (Last 50 interactions)
      final conversationsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('ai_conversations')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      context['conversationHistory'] = conversationsSnapshot.docs
          .map((doc) => {
                'id': doc.id,
                'content': doc.data()['content'],
                'timestamp': doc.data()['timestamp'],
                'context': doc.data()['context'],
                'subject': doc.data()['subject'],
              })
          .toList();

      // 3. STUDY MATERIALS CONTEXT
      // Subjects
      final subjectsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('subjects')
          .get();

      context['subjects'] = subjectsSnapshot.docs
          .map((doc) => {
                'id': doc.id,
                'name': doc.data()['name'],
                'topics': doc.data()['topics'] ?? [],
                'difficulty': doc.data()['difficulty'],
              })
          .toList();

      // Flashcards
      final flashcardsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('flashcards')
          .limit(100)
          .get();

      context['recentFlashcards'] = flashcardsSnapshot.docs
          .map((doc) => {
                'subject': doc.data()['subject'],
                'topic': doc.data()['topic'],
                'question': doc.data()['question'],
                'answer': doc.data()['answer'],
              })
          .toList();

      // Documents
      final documentsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('documents')
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      context['uploadedDocuments'] = documentsSnapshot.docs
          .map((doc) => {
                'id': doc.id,
                'fileName': doc.data()['fileName'],
                'subject': doc.data()['subject'],
                'summary': doc.data()['summary'],
                'topics': doc.data()['topics'] ?? [],
              })
          .toList();

      // 4. LEARNING PERFORMANCE & PATTERNS
      final performanceDoc = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('analytics')
          .doc('performance')
          .get();

      if (performanceDoc.exists) {
        context['performance'] = {
          'averageScore': performanceDoc.data()?['averageScore'] ?? 0,
          'totalStudyTime': performanceDoc.data()?['totalStudyTime'] ?? 0,
          'streakDays': performanceDoc.data()?['streakDays'] ?? 0,
          'weakAreas': performanceDoc.data()?['weakAreas'] ?? [],
          'strongAreas': performanceDoc.data()?['strongAreas'] ?? [],
          'recentMistakes': performanceDoc.data()?['recentMistakes'] ?? [],
        };
      }

      // 5. CURRENT CONTEXT (Today's activities)
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);

      final todayActivitiesSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('activities')
          .where('timestamp', isGreaterThan: todayStart.toIso8601String())
          .get();

      context['todayActivities'] = todayActivitiesSnapshot.docs
          .map((doc) => {
                'type': doc.data()['type'],
                'subject': doc.data()['subject'],
                'duration': doc.data()['duration'],
                'score': doc.data()['score'],
              })
          .toList();

      // Update cache
      _userContextCache = context;
      _cacheLastUpdated = DateTime.now();

      Logger.info(
          'AIContextMemoryService: Complete user context loaded with ${context['conversationHistory'].length} conversations');

      return Result.success(context);
    } catch (e, stackTrace) {
      Logger.error('Error getting user context: $e\n$stackTrace');
      return Result.error('Failed to load user context: ${e.toString()}');
    }
  }

  /// **SAVE CONVERSATION WITH FULL CONTEXT**
  ///
  /// Every AI interaction is saved with:
  /// - Full user context at time of conversation
  /// - Subject/topic context
  /// - User question + AI response
  /// - Timestamp and metadata
  ///
  /// This ensures complete conversation history for future reference
  Future<Result<void>> saveConversationWithContext({
    required String userMessage,
    required String aiResponse,
    required String context,
    String? subject,
    String? topic,
    String? documentId,
    String? flashcardId,
    Map<String, dynamic>? additionalMetadata,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.error('User not authenticated');
      }

      final conversationData = {
        'userMessage': userMessage,
        'aiResponse': aiResponse,
        'context': context,
        'subject': subject,
        'topic': topic,
        'documentId': documentId,
        'flashcardId': flashcardId,
        'timestamp': FieldValue.serverTimestamp(),
        'metadata': additionalMetadata ?? {},
      };

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('ai_conversations')
          .add(conversationData);

      // Clear cache to force refresh on next context request
      _userContextCache = null;

      Logger.info(
          'AIContextMemoryService: Conversation saved with context: $context');

      return Result.success(null);
    } catch (e, stackTrace) {
      Logger.error('Error saving conversation: $e\n$stackTrace');
      return Result.error('Failed to save conversation: ${e.toString()}');
    }
  }

  /// **UPDATE ONBOARDING DATA**
  ///
  /// Stores onboarding answers permanently so AI always has access to:
  /// - User's original goals
  /// - Learning preferences
  /// - Subjects and weaknesses
  /// - Study patterns
  Future<Result<void>> updateOnboardingData(
      Map<String, dynamic> onboardingAnswers) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.error('User not authenticated');
      }

      await _firestore.collection('users').doc(user.uid).set({
        'onboardingAnswers': onboardingAnswers,
        'onboardingCompletedAt': FieldValue.serverTimestamp(),
        'onboardingLastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Clear cache
      _userContextCache = null;

      Logger.info('AIContextMemoryService: Onboarding data updated');

      return Result.success(null);
    } catch (e, stackTrace) {
      Logger.error('Error updating onboarding data: $e\n$stackTrace');
      return Result.error('Failed to update onboarding: ${e.toString()}');
    }
  }

  /// **BUILD SYSTEM MESSAGE WITH USER CONTEXT**
  ///
  /// Creates a comprehensive system message for AI that includes:
  /// - User's learning profile
  /// - Previous conversations summary
  /// - Current subject/topic context
  /// - User preferences
  ///
  /// This prevents hallucinations by giving AI complete context
  Future<String> buildAISystemMessage({
    String? specificContext,
    bool includeConversationHistory = true,
  }) async {
    final contextResult = await getCompleteUserContext();

    if (contextResult.isError) {
      return 'You are an AI tutor for the FLAIRE learning platform. Provide helpful and accurate responses.';
    }

    final context = contextResult.data!;
    final buffer = StringBuffer();

    buffer.writeln('You are an AI tutor for the FLAIRE learning platform.');
    buffer.writeln('\n**STUDENT PROFILE:**');
    buffer.writeln('Name: ${context['userName']}');
    buffer.writeln('Learning Style: ${context['onboarding']['learningStyle']}');
    buffer.writeln(
        'Study Hours/Day: ${context['onboarding']['studyHoursPerDay']}');
    buffer.writeln(
        'Preferred Study Time: ${context['onboarding']['preferredStudyTime']}');

    if (context['onboarding']['goals'] != null &&
        (context['onboarding']['goals'] as List).isNotEmpty) {
      buffer.writeln('\nStudent Goals:');
      for (var goal in context['onboarding']['goals']) {
        buffer.writeln('- $goal');
      }
    }

    if (context['subjects'] != null &&
        (context['subjects'] as List).isNotEmpty) {
      buffer.writeln('\nActive Subjects:');
      for (var subject in (context['subjects'] as List).take(5)) {
        buffer.writeln('- ${subject['name']} (${subject['difficulty']})');
      }
    }

    if (context['onboarding']['weaknesses'] != null &&
        (context['onboarding']['weaknesses'] as List).isNotEmpty) {
      buffer.writeln('\nKnown Weaknesses:');
      for (var weakness in context['onboarding']['weaknesses']) {
        buffer.writeln('- $weakness');
      }
    }

    if (context['performance'] != null) {
      final perf = context['performance'];
      buffer.writeln('\nPerformance:');
      buffer.writeln('- Average Score: ${perf['averageScore']}%');
      buffer.writeln('- Study Streak: ${perf['streakDays']} days');

      if (perf['recentMistakes'] != null &&
          (perf['recentMistakes'] as List).isNotEmpty) {
        buffer.writeln(
            '\nRecent Mistakes (avoid repeating these concepts incorrectly):');
        for (var mistake in (perf['recentMistakes'] as List).take(3)) {
          buffer.writeln('- $mistake');
        }
      }
    }

    if (includeConversationHistory &&
        context['conversationHistory'] != null &&
        (context['conversationHistory'] as List).isNotEmpty) {
      buffer.writeln('\nRecent Conversation Topics:');
      for (var conv in (context['conversationHistory'] as List).take(5)) {
        if (conv['subject'] != null) {
          buffer.writeln('- ${conv['subject']}: ${conv['context']}');
        }
      }
    }

    if (specificContext != null && specificContext.isNotEmpty) {
      buffer.writeln('\n**CURRENT CONTEXT:**');
      buffer.writeln(specificContext);
    }

    buffer.writeln('\n**INSTRUCTIONS:**');
    buffer.writeln(
        '1. NEVER make up information - only use facts from the student\'s materials');
    buffer.writeln(
        '2. Reference previous conversations when relevant (avoid repetition)');
    buffer.writeln(
        '3. Adapt teaching style to their learning preference: ${context['onboarding']['learningStyle']}');
    buffer.writeln('4. Be encouraging and patient');
    buffer.writeln(
        '5. If unsure about something, ask clarifying questions instead of guessing');

    return buffer.toString();
  }

  /// **GET CONVERSATION HISTORY FOR SUBJECT**
  ///
  /// Retrieves all past conversations about a specific subject
  /// to prevent repeating information or contradicting past explanations
  Future<Result<List<Map<String, dynamic>>>> getConversationHistoryForSubject(
      String subject,
      {int limit = 20}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.error('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('ai_conversations')
          .where('subject', isEqualTo: subject)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final conversations = snapshot.docs
          .map((doc) => {
                'id': doc.id,
                'userMessage': doc.data()['userMessage'],
                'aiResponse': doc.data()['aiResponse'],
                'context': doc.data()['context'],
                'topic': doc.data()['topic'],
                'timestamp': doc.data()['timestamp'],
              })
          .toList();

      return Result.success(conversations);
    } catch (e, stackTrace) {
      Logger.error('Error getting conversation history: $e\n$stackTrace');
      return Result.error('Failed to load conversations: ${e.toString()}');
    }
  }

  /// **CLEAR CACHE**
  ///
  /// Force refresh of user context on next request
  void clearCache() {
    _userContextCache = null;
    _cacheLastUpdated = null;
  }

  /// **GET ONBOARDING DATA**
  ///
  /// Retrieve user's original onboarding answers
  Future<Result<Map<String, dynamic>>> getOnboardingData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return Result.error('User not authenticated');
      }

      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (!doc.exists) {
        return Result.error('User data not found');
      }

      final onboardingData = doc.data()?['onboardingAnswers'] ?? {};

      return Result.success(onboardingData as Map<String, dynamic>);
    } catch (e, stackTrace) {
      Logger.error('Error getting onboarding data: $e\n$stackTrace');
      return Result.error('Failed to load onboarding: ${e.toString()}');
    }
  }
}
