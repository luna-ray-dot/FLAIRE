import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';
import 'web_search_service.dart';
import 'ai/claude_service.dart';
import 'flashcard_progression_service.dart';

/// Handles function calling for Gemini Live API during voice conversations
///
/// Supports:
/// - Web search integration
/// - Flashcard access
/// - Quiz generation
/// - Study material lookup
/// - Custom function execution
///
/// Usage:
/// ```dart
/// final handler = FunctionCallHandler();
///
/// // Get function definitions for Gemini
/// final functions = handler.getFunctionDefinitions();
///
/// // Execute a function call
/// final result = await handler.executeFunction(name, arguments);
/// ```
class FunctionCallHandler {
  // Available functions that Gemini can call
  final List<FunctionDefinition> _functions = [];

  // Service instances for production functionality
  final WebSearchService _webSearchService = WebSearchService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ClaudeService _claudeService = ClaudeService();
  final FlashcardProgressionService _progressionService =
      FlashcardProgressionService();

  FunctionCallHandler() {
    _registerFunctions();
  }

  /// Register all available functions
  void _registerFunctions() {
    // 1. Web Search Function
    _functions.add(FunctionDefinition(
      name: 'search_web',
      description:
          'Search the internet for current information, facts, or answers to questions. Use this when you need up-to-date information that you might not have in your training data.',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {
            'type': 'string',
            'description': 'The search query to look up on the internet',
          },
          'num_results': {
            'type': 'integer',
            'description': 'Number of search results to return (default: 3)',
            'default': 3,
          },
        },
        'required': ['query'],
      },
    ));

    // 2. Get Flashcards Function
    _functions.add(FunctionDefinition(
      name: 'get_flashcards',
      description:
          'Retrieve flashcards for a specific subject or topic. Use this when the user asks to review, study, or practice flashcards.',
      parameters: {
        'type': 'object',
        'properties': {
          'subject': {
            'type': 'string',
            'description':
                'The subject or topic to get flashcards for (e.g., "mathematics", "biology", "history")',
          },
          'limit': {
            'type': 'integer',
            'description':
                'Maximum number of flashcards to return (default: 10)',
            'default': 10,
          },
        },
        'required': ['subject'],
      },
    ));

    // 3. Create Quiz Function
    _functions.add(FunctionDefinition(
      name: 'create_quiz',
      description:
          'Generate a quiz on a specific topic. Use this when the user wants to test their knowledge or practice questions.',
      parameters: {
        'type': 'object',
        'properties': {
          'topic': {
            'type': 'string',
            'description': 'The topic to create a quiz about',
          },
          'num_questions': {
            'type': 'integer',
            'description': 'Number of questions to generate (default: 5)',
            'default': 5,
          },
          'difficulty': {
            'type': 'string',
            'description': 'Difficulty level: easy, medium, or hard',
            'enum': ['easy', 'medium', 'hard'],
            'default': 'medium',
          },
        },
        'required': ['topic'],
      },
    ));

    // 4. Get Learning Resources Function
    _functions.add(FunctionDefinition(
      name: 'get_learning_resources',
      description:
          'Find learning resources, study materials, or educational content for a topic. Use this when the user needs study materials or wants to learn more about something.',
      parameters: {
        'type': 'object',
        'properties': {
          'topic': {
            'type': 'string',
            'description': 'The topic to find learning resources for',
          },
          'resource_type': {
            'type': 'string',
            'description': 'Type of resource: videos, articles, books, or all',
            'enum': ['videos', 'articles', 'books', 'all'],
            'default': 'all',
          },
        },
        'required': ['topic'],
      },
    ));

    // 5. Get User Progress Function
    _functions.add(FunctionDefinition(
      name: 'get_user_progress',
      description:
          'Retrieve the user\'s learning progress, completed lessons, or study statistics. Use this when the user asks about their progress or achievements.',
      parameters: {
        'type': 'object',
        'properties': {
          'subject': {
            'type': 'string',
            'description':
                'Optional: filter by specific subject. Leave empty for overall progress.',
          },
        },
        'required': [],
      },
    ));

    Logger.info(
        '✅ Registered ${_functions.length} functions for Gemini Live API');
  }

  /// Get function definitions for Gemini setup message
  List<Map<String, dynamic>> getFunctionDefinitions() {
    return _functions.map((f) => f.toJson()).toList();
  }

  /// Execute a function call from Gemini
  Future<FunctionResult> executeFunction(
    String functionName,
    Map<String, dynamic> arguments,
  ) async {
    Logger.info('📞 Executing function: $functionName');
    Logger.info('   Arguments: ${jsonEncode(arguments)}');

    try {
      switch (functionName) {
        case 'search_web':
          return await _searchWeb(arguments);
        case 'get_flashcards':
          return await _getFlashcards(arguments);
        case 'create_quiz':
          return await _createQuiz(arguments);
        case 'get_learning_resources':
          return await _getLearningResources(arguments);
        case 'get_user_progress':
          return await _getUserProgress(arguments);
        default:
          return FunctionResult.error(
            'Unknown function: $functionName',
          );
      }
    } catch (e) {
      Logger.error('Function execution error: $e');
      return FunctionResult.error(
        'Failed to execute $functionName: $e',
      );
    }
  }

  /// Search the web
  Future<FunctionResult> _searchWeb(Map<String, dynamic> args) async {
    final query = args['query'] as String;
    final numResults = (args['num_results'] as int?) ?? 3;

    Logger.info('🔍 Searching web: "$query" ($numResults results)');

    try {
      // Use the production web search service
      final searchResult = await _webSearchService.search(query);

      if (searchResult.answer.contains('Error') ||
          searchResult.answer.contains('failed')) {
        return FunctionResult.error(
          'Web search failed: ${searchResult.answer}',
        );
      }

      return FunctionResult.success({
        'query': query,
        'answer': searchResult.answer,
        'source': searchResult.source,
        'url': searchResult.url,
        'summary':
            'Found information from ${searchResult.source}: ${searchResult.answer.substring(0, searchResult.answer.length > 200 ? 200 : searchResult.answer.length)}...',
      });
    } catch (e) {
      Logger.error('Web search error: $e');
      return FunctionResult.error(
        'Failed to search the web: $e',
      );
    }
  }

  /// Get flashcards for a subject
  Future<FunctionResult> _getFlashcards(Map<String, dynamic> args) async {
    final subject = args['subject'] as String;
    final limit = (args['limit'] as int?) ?? 10;

    Logger.info('🎴 Getting flashcards: "$subject" (limit: $limit)');

    try {
      final user = _auth.currentUser;
      if (user == null) {
        return FunctionResult.error('User not authenticated');
      }

      // Query flashcards from Firestore
      final querySnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: user.uid)
          .where('subject', isEqualTo: subject)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return FunctionResult.success({
          'flashcards': [],
          'total': 0,
          'subject': subject,
          'message': 'No flashcards found for $subject',
        });
      }

      final flashcards = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'question': data['question'] ?? data['front'] ?? data['concept'],
          'answer': data['explanation'] ?? data['back'] ?? data['conceptNotes'],
          'difficulty': data['difficulty'] ?? 'medium',
          'topic': data['topic'] ?? subject,
          'reviewCount': data['reviewCount'] ?? 0,
        };
      }).toList();

      return FunctionResult.success({
        'flashcards': flashcards,
        'total': flashcards.length,
        'subject': subject,
        'message': 'Found ${flashcards.length} flashcards for $subject',
      });
    } catch (e) {
      Logger.error('Error retrieving flashcards: $e');
      return FunctionResult.error(
        'Failed to retrieve flashcards: $e',
      );
    }
  }

  /// Create a quiz
  Future<FunctionResult> _createQuiz(Map<String, dynamic> args) async {
    final topic = args['topic'] as String;
    final numQuestions = (args['num_questions'] as int?) ?? 5;
    final difficulty = (args['difficulty'] as String?) ?? 'medium';

    Logger.info(
        '📝 Creating quiz: "$topic" ($numQuestions questions, $difficulty)');

    try {
      // Generate contextual text for quiz generation
      final contextText = '''
Topic: $topic
Difficulty: $difficulty

Create a comprehensive quiz covering key concepts, definitions, applications, and real-world scenarios related to $topic.
Include clear explanations for each answer to help the student learn from their mistakes.
''';

      // Use Claude service to generate quiz questions
      final questions = await _claudeService.generateQuestions(
        text: contextText,
        count: numQuestions,
        difficulty: difficulty,
        subject: topic,
      );

      if (questions.isEmpty) {
        return FunctionResult.error(
          'Failed to generate quiz questions for $topic',
        );
      }

      // Format questions for voice response
      final quiz = {
        'topic': topic,
        'difficulty': difficulty,
        'questionCount': questions.length,
        'questions': questions.map((q) {
          return {
            'id': q['id'],
            'question': q['question'],
            'options': q['options'],
            'correct_answer': q['correctAnswer'],
            'explanation': q['explanation'],
            'hint': q['hint'],
          };
        }).toList(),
      };

      return FunctionResult.success({
        'quiz': quiz,
        'message':
            'Generated a $difficulty quiz on $topic with ${questions.length} questions',
        'summary':
            'Quiz ready! ${questions.length} questions on $topic at $difficulty level',
      });
    } catch (e) {
      Logger.error('Error generating quiz: $e');
      return FunctionResult.error(
        'Failed to generate quiz: $e',
      );
    }
  }

  /// Get learning resources
  Future<FunctionResult> _getLearningResources(
      Map<String, dynamic> args) async {
    final topic = args['topic'] as String;
    final resourceType = (args['resource_type'] as String?) ?? 'all';

    Logger.info(
        '📚 Getting learning resources: "$topic" (type: $resourceType)');

    try {
      final user = _auth.currentUser;
      if (user == null) {
        return FunctionResult.error('User not authenticated');
      }

      final resources = <Map<String, dynamic>>[];

      // Query study materials/documents from Firestore
      final materialsQuery = await _firestore
          .collection('documents')
          .where('userId', isEqualTo: user.uid)
          .where('subject', isEqualTo: topic)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      for (final doc in materialsQuery.docs) {
        final data = doc.data();
        resources.add({
          'id': doc.id,
          'title': data['title'] ?? 'Untitled Document',
          'type': 'document',
          'subject': data['subject'] ?? topic,
          'pageCount': data['pageCount'] ?? 0,
          'uploadedAt': data['createdAt'] != null
              ? (data['createdAt'] as Timestamp).toDate().toString()
              : 'Unknown',
        });
      }

      // Query saved notes
      final notesQuery = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_notes')
          .where('subject', isEqualTo: topic)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      for (final doc in notesQuery.docs) {
        final data = doc.data();
        resources.add({
          'id': doc.id,
          'title': data['topic'] ?? 'Study Note',
          'type': 'note',
          'content': data['content'] ?? '',
          'noteType': data['noteType'] ?? 'summary',
          'relevanceScore': data['relevanceScore'] ?? 0.0,
        });
      }

      // If no resources found, suggest web search
      if (resources.isEmpty) {
        return FunctionResult.success({
          'resources': [],
          'topic': topic,
          'message':
              'No local resources found for $topic. Would you like me to search the web for learning materials?',
          'suggestion': 'Try searching the web for tutorials and guides',
        });
      }

      return FunctionResult.success({
        'resources': resources,
        'topic': topic,
        'total': resources.length,
        'message': 'Found ${resources.length} learning resources for $topic',
      });
    } catch (e) {
      Logger.error('Error retrieving learning resources: $e');
      return FunctionResult.error(
        'Failed to retrieve learning resources: $e',
      );
    }
  }

  /// Get user progress
  Future<FunctionResult> _getUserProgress(Map<String, dynamic> args) async {
    final subject = args['subject'] as String?;

    Logger.info(
        '📊 Getting user progress${subject != null ? ' for: $subject' : ''}');

    try {
      final user = _auth.currentUser;
      if (user == null) {
        return FunctionResult.error('User not authenticated');
      }

      // Get overall progression stats from FlashcardProgressionService
      final progressStats =
          await _progressionService.getUserProgressionStats(user.uid);

      // Get study sessions data
      final sessionsQuery = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: user.uid)
          .orderBy('startTime', descending: true)
          .limit(100)
          .get();

      // Calculate total study time
      int totalStudyMinutes = 0;
      final Map<String, int> subjectTime = {};

      for (final doc in sessionsQuery.docs) {
        final data = doc.data();
        final duration = data['duration'] as int? ?? 0;
        totalStudyMinutes += duration;

        if (subject != null && data['subject'] == subject) {
          subjectTime[subject] = (subjectTime[subject] ?? 0) + duration;
        }
      }

      // Get subject-specific progress if requested
      Map<String, dynamic>? subjectProgress;
      if (subject != null) {
        // Query flashcards for subject
        final flashcardsQuery = await _firestore
            .collection('flashcards')
            .where('userId', isEqualTo: user.uid)
            .where('subject', isEqualTo: subject)
            .get();

        int totalCards = flashcardsQuery.docs.length;
        int masteredCards = flashcardsQuery.docs
            .where((doc) => (doc.data()['reviewCount'] ?? 0) >= 5)
            .length;

        subjectProgress = {
          'subject': subject,
          'totalCards': totalCards,
          'masteredCards': masteredCards,
          'studyTimeMinutes': subjectTime[subject] ?? 0,
          'masteryPercentage':
              totalCards > 0 ? (masteredCards / totalCards * 100).round() : 0,
        };
      }

      // Build comprehensive progress report
      final progressReport = {
        'userId': user.uid,
        'level': progressStats.level,
        'totalXP': progressStats.xp,
        'xpToNextLevel': progressStats.xpToNextLevel,
        'currentStreak': progressStats.currentDailyStreak,
        'longestStreak': progressStats.longestDailyStreak,
        'totalFlashcardsCompleted': progressStats.totalFlashcardsCompleted,
        'accuracy': progressStats.totalFlashcardsCompleted > 0
            ? (progressStats.totalCorrectAnswers /
                    progressStats.totalFlashcardsCompleted *
                    100)
                .round()
                .toInt()
            : 0,
        'totalStudyMinutes': totalStudyMinutes,
        'totalStudyHours': (totalStudyMinutes / 60).toStringAsFixed(1),
        'achievementsUnlocked': progressStats.achievementsUnlocked.length,
        'lastActivityDate': progressStats.lastActivityDate.toString(),
      };

      if (subjectProgress != null) {
        progressReport['subjectProgress'] = subjectProgress;
      }

      return FunctionResult.success({
        'progress': progressReport,
        'message': subject != null
            ? 'Your progress in $subject: ${subjectProgress!['masteryPercentage']}% mastery'
            : 'Level ${progressStats.level} • ${progressStats.currentDailyStreak} day streak • ${progressStats.totalFlashcardsCompleted} cards completed',
        'summary': subject != null
            ? 'In $subject, you have mastered ${subjectProgress!['masteredCards']} out of ${subjectProgress['totalCards']} flashcards'
            : 'You are at Level ${progressStats.level} with ${progressStats.xp} XP and a ${progressStats.currentDailyStreak}-day study streak',
      });
    } catch (e) {
      Logger.error('Error retrieving user progress: $e');
      return FunctionResult.error(
        'Failed to retrieve user progress: $e',
      );
    }
  }
}

/// Function definition for Gemini Live API
class FunctionDefinition {
  final String name;
  final String description;
  final Map<String, dynamic> parameters;

  FunctionDefinition({
    required this.name,
    required this.description,
    required this.parameters,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'parameters': parameters,
    };
  }
}

/// Result of a function execution
class FunctionResult {
  final bool success;
  final Map<String, dynamic>? data;
  final String? error;

  FunctionResult._({
    required this.success,
    this.data,
    this.error,
  });

  factory FunctionResult.success(Map<String, dynamic> data) {
    return FunctionResult._(
      success: true,
      data: data,
    );
  }

  factory FunctionResult.error(String error) {
    return FunctionResult._(
      success: false,
      error: error,
    );
  }

  Map<String, dynamic> toJson() {
    if (success) {
      return data ?? {};
    } else {
      return {'error': error};
    }
  }
}
