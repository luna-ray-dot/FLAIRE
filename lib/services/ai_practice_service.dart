import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/gemini_service.dart';
import '../services/spaced_repetition_service.dart';
import '../services/analytics/ai_analytics_service.dart';
import '../services/xp_service.dart';
import '../services/notifications/notification_service.dart';
import '../utils/logger.dart';

/// AI Practice Service - Generates practice questions from real backend data
///
/// Features:
/// - Generates questions from covered materials in subjects
/// - Prioritizes weak spots and failed exam topics
/// - Awards XP for correct answers and session completion
/// - Tracks practice history in Firestore
/// - Sends periodic practice notifications
class AIPracticeService {
  factory AIPracticeService() => _instance;
  AIPracticeService._internal();
  static final AIPracticeService _instance = AIPracticeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GeminiService _geminiService = GeminiService();
  final SpacedRepetitionService _spacedRepetitionService =
      SpacedRepetitionService();
  // ignore: unused_field
  final AIAnalyticsService _aiAnalyticsService = AIAnalyticsService();
  // ignore: unused_field
  final XPService _xpService = XPService();
  final NotificationService _notificationService = NotificationService();

  // XP Constants for Practice
  static const int xpPerCorrectAnswer = 10;
  static const int xpSessionCompletion = 25;
  static const int xpPerfectScore = 50;
  static const int xpHighScore = 30; // 80%+
  static const int xpGoodScore = 15; // 60%+
  static const int xpBonusHardDifficulty = 20;
  static const int xpBonusMediumDifficulty = 10;

  /// Get covered materials for a subject
  Future<List<Map<String, dynamic>>> getCoveredMaterials(String subject) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      // Get study materials marked as covered
      final materialsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_materials')
          .where('subject', isEqualTo: subject)
          .where('isCovered', isEqualTo: true)
          .get();

      final materials = materialsSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
          'topic': data['topic'] ?? '',
          'chapter': data['chapter'] ?? '',
          'content': data['extractedText'] ?? '',
        };
      }).toList();

      // Also get lesson notes
      final notesSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('lesson_notes')
          .where('subject', isEqualTo: subject)
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      for (final doc in notesSnapshot.docs) {
        final data = doc.data();
        materials.add({
          'id': doc.id,
          'name': data['title'] ?? 'Lesson Note',
          'topic': data['topic'] ?? subject,
          'content': data['content'] ?? '',
          'type': 'note',
        });
      }

      return materials;
    } catch (e) {
      Logger.error('Error getting covered materials: $e');
      return [];
    }
  }

  /// Get weak spots for a subject
  Future<List<Map<String, dynamic>>> getWeakSpots(String subject) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      // Get from spaced repetition service
      final weakSpots = await _spacedRepetitionService.getWeakSpots(user.uid);

      // Filter by subject
      return weakSpots.where((spot) {
        final spotSubject = spot['subject']?.toString().toLowerCase() ?? '';
        return spotSubject.contains(subject.toLowerCase()) ||
            subject.toLowerCase().contains(spotSubject);
      }).toList();
    } catch (e) {
      Logger.error('Error getting weak spots: $e');
      return [];
    }
  }

  /// Get failed exam questions for a subject
  Future<List<Map<String, dynamic>>> getFailedExamQuestions(
      String subject) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      // Get failed questions from exam submissions
      final examSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('exam_submissions')
          .where('subject', isEqualTo: subject)
          .orderBy('submittedAt', descending: true)
          .limit(10)
          .get();

      final failedQuestions = <Map<String, dynamic>>[];

      for (final doc in examSnapshot.docs) {
        final data = doc.data();
        final questions = data['questions'] as List<dynamic>? ?? [];
        final answers = data['answers'] as List<dynamic>? ?? [];

        for (int i = 0; i < questions.length; i++) {
          final question = questions[i] as Map<String, dynamic>? ?? {};
          final userAnswer = i < answers.length ? answers[i] : null;
          final correctAnswer = question['correctAnswer'];

          if (userAnswer != correctAnswer) {
            failedQuestions.add({
              'question': question['question'] ?? '',
              'topic': question['topic'] ?? subject,
              'correctAnswer': correctAnswer,
              'userAnswer': userAnswer,
              'options': question['options'] ?? [],
              'explanation': question['explanation'] ?? '',
            });
          }
        }
      }

      return failedQuestions;
    } catch (e) {
      Logger.error('Error getting failed exam questions: $e');
      return [];
    }
  }

  /// Generate practice questions using AI based on real materials
  Future<PracticeSessionResult> generatePracticeQuestions({
    required String subject,
    required String difficulty,
    required int questionCount,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Gather context from real data
      final coveredMaterials = await getCoveredMaterials(subject);
      final weakSpots = await getWeakSpots(subject);
      final failedQuestions = await getFailedExamQuestions(subject);

      // Build context for AI
      final contextBuilder = StringBuffer();

      // Add covered material topics
      if (coveredMaterials.isNotEmpty) {
        contextBuilder.writeln('COVERED TOPICS:');
        for (final material in coveredMaterials.take(10)) {
          contextBuilder.writeln('- ${material['name']}: ${material['topic']}');
          if (material['content'] != null &&
              material['content'].toString().isNotEmpty) {
            final content = material['content'].toString();
            contextBuilder.writeln(
                '  Content: ${content.substring(0, content.length > 500 ? 500 : content.length)}...');
          }
        }
        contextBuilder.writeln();
      }

      // Add weak spots (prioritize these)
      if (weakSpots.isNotEmpty) {
        contextBuilder
            .writeln('WEAK SPOTS TO FOCUS ON (Student struggles with these):');
        for (final spot in weakSpots.take(5)) {
          contextBuilder
              .writeln('- Topic: ${spot['topic'] ?? spot['lessonId']}');
          if (spot['reason'] != null) {
            contextBuilder.writeln('  Reason: ${spot['reason']}');
          }
        }
        contextBuilder.writeln();
      }

      // Add failed questions context
      if (failedQuestions.isNotEmpty) {
        contextBuilder.writeln(
            'PREVIOUSLY FAILED QUESTIONS (Create similar ones for practice):');
        for (final q in failedQuestions.take(5)) {
          contextBuilder.writeln('- ${q['question']}');
        }
        contextBuilder.writeln();
      }

      // If no materials found, use subject knowledge
      if (coveredMaterials.isEmpty &&
          weakSpots.isEmpty &&
          failedQuestions.isEmpty) {
        contextBuilder.writeln(
            'No specific materials found. Generate general $subject questions.');
      }

      // Build the prompt
      final prompt = '''
You are an expert educational quiz generator. Generate $questionCount multiple choice questions for a practice session.

SUBJECT: $subject
DIFFICULTY: $difficulty
STUDENT CONTEXT:
${contextBuilder.toString()}

INSTRUCTIONS:
1. Create questions that test understanding, not just memorization
2. For EASY: Basic recall and simple concepts
3. For MEDIUM: Application and analysis
4. For HARD: Synthesis, evaluation, and complex problem solving
5. Include questions about weak spots if available
6. Create questions similar to previously failed ones for reinforcement
7. Each question must have exactly 4 options (A, B, C, D)
8. Provide clear, educational explanations

Return ONLY valid JSON array in this exact format:
[
  {
    "question": "Question text here?",
    "options": ["Option A text", "Option B text", "Option C text", "Option D text"],
    "correctAnswer": "A",
    "explanation": "Detailed explanation of why this is correct and why other options are wrong.",
    "topic": "Specific topic this question covers",
    "difficulty": "$difficulty"
  }
]

Generate exactly $questionCount questions. Return ONLY the JSON array, no additional text.
''';

      // Call Gemini API
      final result = await _geminiService.sendMessage(
        messages: [
          {'role': 'user', 'content': prompt}
        ],
        systemInstruction:
            'You are an expert educational assessment creator. Generate clear, well-structured multiple choice questions. Always return valid JSON.',
      );

      if (!result.isSuccess || result.data == null) {
        throw Exception(result.errorMessage ?? 'Failed to generate questions');
      }

      // Parse response
      final response = result.data!;
      final jsonString =
          response.replaceAll('```json', '').replaceAll('```', '').trim();

      final List<dynamic> questionsJson = jsonDecode(jsonString);
      final questions = questionsJson
          .map((q) => PracticeQuestion.fromJson(q as Map<String, dynamic>))
          .toList();

      // Create session in Firestore
      final sessionId = await _createPracticeSession(
        userId: user.uid,
        subject: subject,
        difficulty: difficulty,
        questions: questions,
        coveredMaterialsCount: coveredMaterials.length,
        weakSpotsCount: weakSpots.length,
        failedQuestionsCount: failedQuestions.length,
      );

      return PracticeSessionResult(
        sessionId: sessionId,
        questions: questions,
        coveredMaterialsUsed: coveredMaterials.length,
        weakSpotsAddressed: weakSpots.length,
        failedQuestionsReinforced: failedQuestions.length,
      );
    } catch (e) {
      Logger.error('Error generating practice questions: $e');
      rethrow;
    }
  }

  /// Create practice session in Firestore
  Future<String> _createPracticeSession({
    required String userId,
    required String subject,
    required String difficulty,
    required List<PracticeQuestion> questions,
    required int coveredMaterialsCount,
    required int weakSpotsCount,
    required int failedQuestionsCount,
  }) async {
    final sessionData = {
      'userId': userId,
      'subject': subject,
      'difficulty': difficulty,
      'questionCount': questions.length,
      'questions': questions.map((q) => q.toJson()).toList(),
      'answers': <String>[],
      'correctCount': 0,
      'status': 'active',
      'startedAt': FieldValue.serverTimestamp(),
      'coveredMaterialsUsed': coveredMaterialsCount,
      'weakSpotsAddressed': weakSpotsCount,
      'failedQuestionsReinforced': failedQuestionsCount,
      'xpEarned': 0,
    };

    final docRef = await _firestore
        .collection('users')
        .doc(userId)
        .collection('practice_sessions')
        .add(sessionData);

    return docRef.id;
  }

  /// Submit an answer and get result
  Future<AnswerResult> submitAnswer({
    required String sessionId,
    required int questionIndex,
    required String userAnswer,
    required PracticeQuestion question,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final isCorrect =
          userAnswer.toUpperCase() == question.correctAnswer.toUpperCase();

      // Update session in Firestore
      final sessionRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .doc(sessionId);

      await sessionRef.update({
        'answers': FieldValue.arrayUnion([
          {
            'questionIndex': questionIndex,
            'userAnswer': userAnswer,
            'isCorrect': isCorrect,
            'answeredAt': DateTime.now().toIso8601String(),
          }
        ]),
        if (isCorrect) 'correctCount': FieldValue.increment(1),
      });

      // Track in spaced repetition
      await _spacedRepetitionService.updateRepetitionData(
        lessonId: '${question.topic}_$questionIndex',
        userId: user.uid,
        quality: isCorrect ? 5 : 2, // 5 = perfect recall, 2 = incorrect
      );

      return AnswerResult(
        isCorrect: isCorrect,
        correctAnswer: question.correctAnswer,
        explanation: question.explanation,
        xpEarned: isCorrect ? xpPerCorrectAnswer : 0,
      );
    } catch (e) {
      Logger.error('Error submitting answer: $e');
      rethrow;
    }
  }

  /// Complete practice session and award XP
  Future<SessionCompletionResult> completeSession({
    required String sessionId,
    required int correctCount,
    required int totalQuestions,
    required String difficulty,
    required String subject,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Calculate XP
      int totalXP = 0;
      final xpBreakdown = <String, int>{};

      // XP for correct answers
      final correctXP = correctCount * xpPerCorrectAnswer;
      xpBreakdown['correctAnswers'] = correctXP;
      totalXP += correctXP;

      // Completion bonus
      xpBreakdown['completion'] = xpSessionCompletion;
      totalXP += xpSessionCompletion;

      // Performance bonus
      final percentage = (correctCount / totalQuestions) * 100;
      if (percentage == 100) {
        xpBreakdown['perfectScore'] = xpPerfectScore;
        totalXP += xpPerfectScore;
      } else if (percentage >= 80) {
        xpBreakdown['highScore'] = xpHighScore;
        totalXP += xpHighScore;
      } else if (percentage >= 60) {
        xpBreakdown['goodScore'] = xpGoodScore;
        totalXP += xpGoodScore;
      }

      // Difficulty bonus
      if (difficulty.toLowerCase() == 'hard') {
        xpBreakdown['hardDifficulty'] = xpBonusHardDifficulty;
        totalXP += xpBonusHardDifficulty;
      } else if (difficulty.toLowerCase() == 'medium') {
        xpBreakdown['mediumDifficulty'] = xpBonusMediumDifficulty;
        totalXP += xpBonusMediumDifficulty;
      }

      // Update session
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .doc(sessionId)
          .update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'correctCount': correctCount,
        'score': percentage,
        'xpEarned': totalXP,
        'xpBreakdown': xpBreakdown,
      });

      // Award XP to user
      await _awardXP(user.uid, totalXP, subject, xpBreakdown);

      // Update user stats
      await _updateUserPracticeStats(
          user.uid, correctCount, totalQuestions, percentage);

      return SessionCompletionResult(
        score: percentage,
        correctCount: correctCount,
        totalQuestions: totalQuestions,
        xpEarned: totalXP,
        xpBreakdown: xpBreakdown,
        passed: percentage >= 60,
      );
    } catch (e) {
      Logger.error('Error completing session: $e');
      rethrow;
    }
  }

  /// Award XP to user
  Future<void> _awardXP(
      String userId, int xp, String subject, Map<String, int> breakdown) async {
    try {
      // Update user's total XP
      final userRef = _firestore.collection('users').doc(userId);

      await userRef.update({
        'totalXP': FieldValue.increment(xp),
        'practiceXP': FieldValue.increment(xp),
      });

      // Log XP history
      await userRef.collection('xp_history').add({
        'amount': xp,
        'source': 'practice_session',
        'subject': subject,
        'breakdown': breakdown,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Update subject-specific XP
      await userRef.collection('subject_progress').doc(subject).set({
        'xp': FieldValue.increment(xp),
        'lastPractice': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Logger.info('Awarded $xp XP to user $userId for practice');
    } catch (e) {
      Logger.error('Error awarding XP: $e');
    }
  }

  /// Update user practice stats
  Future<void> _updateUserPracticeStats(
    String userId,
    int correct,
    int total,
    double score,
  ) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'practiceStats.totalSessions': FieldValue.increment(1),
        'practiceStats.totalQuestions': FieldValue.increment(total),
        'practiceStats.totalCorrect': FieldValue.increment(correct),
        'practiceStats.lastPractice': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error updating practice stats: $e');
    }
  }

  /// Get practice history for user
  Future<List<Map<String, dynamic>>> getPracticeHistory(
      {int limit = 10}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .where('status', isEqualTo: 'completed')
          .orderBy('completedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => {
                'id': doc.id,
                ...doc.data(),
              })
          .toList();
    } catch (e) {
      Logger.error('Error getting practice history: $e');
      return [];
    }
  }

  /// Schedule periodic practice notifications
  Future<void> schedulePeriodicPracticeNotification() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      // Get user's subjects
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};
      final subjects = List<String>.from(userData['subjects'] ?? []);

      if (subjects.isEmpty) return;

      // Pick a random subject
      final randomSubject =
          subjects[DateTime.now().millisecond % subjects.length];

      // Get weak spots for motivation
      final weakSpots = await getWeakSpots(randomSubject);

      String message = 'Time to practice $randomSubject! 📚';
      if (weakSpots.isNotEmpty) {
        message =
            'You have ${weakSpots.length} weak spots in $randomSubject. Practice now to improve! 💪';
      }

      // Schedule notification
      await _notificationService.showLocalNotification(
        title: '🎯 Practice Time!',
        body: message,
        payload: 'practice:$randomSubject',
      );

      Logger.info('Scheduled practice notification for $randomSubject');
    } catch (e) {
      Logger.error('Error scheduling practice notification: $e');
    }
  }

  /// Generate quick practice question for notification
  Future<PracticeQuestion?> generateQuickQuestion(String subject) async {
    try {
      final result = await generatePracticeQuestions(
        subject: subject,
        difficulty: 'Medium',
        questionCount: 1,
      );

      return result.questions.isNotEmpty ? result.questions.first : null;
    } catch (e) {
      Logger.error('Error generating quick question: $e');
      return null;
    }
  }
}

/// Practice question model
class PracticeQuestion {
  final String question;
  final List<String> options;
  final String correctAnswer;
  final String explanation;
  final String topic;
  final String difficulty;
  String? userAnswer;
  bool? isCorrect;

  PracticeQuestion({
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.topic,
    required this.difficulty,
    this.userAnswer,
    this.isCorrect,
  });

  factory PracticeQuestion.fromJson(Map<String, dynamic> json) {
    return PracticeQuestion(
      question: json['question'] ?? '',
      options: List<String>.from(json['options'] ?? []),
      correctAnswer: json['correctAnswer'] ?? 'A',
      explanation: json['explanation'] ?? '',
      topic: json['topic'] ?? '',
      difficulty: json['difficulty'] ?? 'Medium',
    );
  }

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'correctAnswer': correctAnswer,
        'explanation': explanation,
        'topic': topic,
        'difficulty': difficulty,
      };
}

/// Practice session result
class PracticeSessionResult {
  final String sessionId;
  final List<PracticeQuestion> questions;
  final int coveredMaterialsUsed;
  final int weakSpotsAddressed;
  final int failedQuestionsReinforced;

  PracticeSessionResult({
    required this.sessionId,
    required this.questions,
    required this.coveredMaterialsUsed,
    required this.weakSpotsAddressed,
    required this.failedQuestionsReinforced,
  });
}

/// Answer result
class AnswerResult {
  final bool isCorrect;
  final String correctAnswer;
  final String explanation;
  final int xpEarned;

  AnswerResult({
    required this.isCorrect,
    required this.correctAnswer,
    required this.explanation,
    required this.xpEarned,
  });
}

/// Session completion result
class SessionCompletionResult {
  final double score;
  final int correctCount;
  final int totalQuestions;
  final int xpEarned;
  final Map<String, int> xpBreakdown;
  final bool passed;

  SessionCompletionResult({
    required this.score,
    required this.correctCount,
    required this.totalQuestions,
    required this.xpEarned,
    required this.xpBreakdown,
    required this.passed,
  });
}
