import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart';
import '../services/study_materials_service.dart';

class PracticeModeService {
  factory PracticeModeService() => _instance;
  PracticeModeService._internal();
  static final PracticeModeService _instance = PracticeModeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final StudyMaterialsService _materialsService = StudyMaterialsService();

  Future<PracticeSession> createPracticeSession({
    required List<String> materialIds,
    required int questionCount,
    required BattleDifficulty difficulty,
    required bool isTimed,
    required int? timeLimit,
    required bool showHints,
    required bool showExplanations,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Get questions from materials
      final questions = await _materialsService.getQuestionsFromPools(
        materialIds: materialIds,
        questionCount: questionCount,
        difficulty: difficulty,
      );

      if (questions.isEmpty) throw Exception('No questions available');

      // Create practice session
      final session = PracticeSession(
        id: '',
        userId: user.uid,
        materialIds: materialIds,
        questions: questions,
        difficulty: difficulty,
        isTimed: isTimed,
        timeLimit: timeLimit,
        showHints: showHints,
        showExplanations: showExplanations,
        currentQuestionIndex: 0,
        answers: [],
        startTime: DateTime.now(),
        status: PracticeStatus.active,
      );

      // Save to database
      final docRef = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .add(session.toMap());

      return session.copyWith(id: docRef.id);
    } catch (e) {
      throw Exception('Failed to create practice session: $e');
    }
  }

  Future<String?> submitAnswer({
    required String sessionId,
    required String answer,
    required int timeSpent,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final sessionRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .doc(sessionId);

      final sessionDoc = await sessionRef.get();
      if (!sessionDoc.exists) return 'Session not found';

      final session = PracticeSession.fromMap(sessionDoc.data()!);

      if (session.status != PracticeStatus.active) {
        return 'Session is not active';
      }

      // Update session with answer
      final updatedAnswers = [...session.answers, answer];
      final nextQuestionIndex = session.currentQuestionIndex + 1;

      final isComplete = nextQuestionIndex >= session.questions.length;
      final newStatus =
          isComplete ? PracticeStatus.completed : PracticeStatus.active;

      await sessionRef.update({
        'answers': updatedAnswers,
        'currentQuestionIndex': nextQuestionIndex,
        'status': newStatus.name,
        if (isComplete) 'endTime': DateTime.now(),
      });

      return null; // Success
    } catch (e) {
      return 'Failed to submit answer: $e';
    }
  }

  Future<PracticeResult> completeSession(String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final sessionRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .doc(sessionId);

      final sessionDoc = await sessionRef.get();
      if (!sessionDoc.exists) throw Exception('Session not found');

      final session = PracticeSession.fromMap(sessionDoc.data()!);

      // Calculate results
      final result = _calculatePracticeResult(session);

      // Update session with results
      await sessionRef.update({
        'status': PracticeStatus.completed.name,
        'endTime': DateTime.now(),
        'result': result.toMap(),
      });

      return result;
    } catch (e) {
      throw Exception('Failed to complete session: $e');
    }
  }

  PracticeResult _calculatePracticeResult(PracticeSession session) {
    int correctAnswers = 0;
    final questionResults = <QuestionResult>[];

    for (int i = 0; i < session.questions.length; i++) {
      final question = session.questions[i];
      final userAnswer = i < session.answers.length ? session.answers[i] : '';
      final isCorrect = userAnswer == question.correctAnswer;

      if (isCorrect) correctAnswers++;

      questionResults.add(QuestionResult(
        question: question,
        userAnswer: userAnswer,
        isCorrect: isCorrect,
        timeSpent: 0, // Would need to track this
      ));
    }

    final percentage = session.questions.isNotEmpty
        ? (correctAnswers / session.questions.length) * 100
        : 0.0;

    final duration = session.endTime != null
        ? session.endTime!.difference(session.startTime)
        : Duration.zero;

    return PracticeResult(
      sessionId: session.id,
      totalQuestions: session.questions.length,
      correctAnswers: correctAnswers,
      percentage: percentage,
      duration: duration,
      questionResults: questionResults,
      completedAt: DateTime.now(),
    );
  }

  Future<List<PracticeSession>> getUserPracticeSessions(
      {int limit = 20}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .orderBy('startTime', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => PracticeSession.fromMap(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<PracticeSession?> getPracticeSession(String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('practice_sessions')
          .doc(sessionId)
          .get();

      if (!doc.exists) return null;
      return PracticeSession.fromMap(doc.data()!);
    } catch (e) {
      return null;
    }
  }

  Stream<PracticeSession?> watchPracticeSession(String sessionId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('practice_sessions')
        .doc(sessionId)
        .snapshots()
        .map((doc) => doc.exists ? PracticeSession.fromMap(doc.data()!) : null);
  }

  Future<Map<String, dynamic>> getPracticeStats() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return {};

      final sessions = await getUserPracticeSessions(limit: 100);

      if (sessions.isEmpty) return {};

      final int totalSessions = sessions.length;
      final int completedSessions =
          sessions.where((s) => s.status == PracticeStatus.completed).length;
      double averageScore = 0.0;
      int totalQuestions = 0;
      int totalCorrect = 0;
      Duration totalTime = Duration.zero;

      for (final session in sessions) {
        if (session.result != null) {
          averageScore += session.result!.percentage;
          totalQuestions += session.result!.totalQuestions;
          totalCorrect += session.result!.correctAnswers;
          totalTime += session.result!.duration;
        }
      }

      if (completedSessions > 0) {
        averageScore /= completedSessions;
      }

      return {
        'totalSessions': totalSessions,
        'completedSessions': completedSessions,
        'averageScore': averageScore,
        'totalQuestions': totalQuestions,
        'totalCorrect': totalCorrect,
        'totalTime': totalTime.inMinutes,
        'accuracy':
            totalQuestions > 0 ? (totalCorrect / totalQuestions) * 100 : 0.0,
      };
    } catch (e) {
      return {};
    }
  }
}

enum PracticeStatus { active, completed, abandoned }

class PracticeSession {
  const PracticeSession({
    required this.id,
    required this.userId,
    required this.materialIds,
    required this.questions,
    required this.difficulty,
    required this.isTimed,
    this.timeLimit,
    required this.showHints,
    required this.showExplanations,
    required this.currentQuestionIndex,
    required this.answers,
    required this.startTime,
    this.endTime,
    required this.status,
    this.result,
  });

  factory PracticeSession.fromMap(Map<String, dynamic> map) {
    return PracticeSession(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      materialIds: List<String>.from(map['materialIds'] ?? []),
      questions: (map['questions'] as List<dynamic>?)
              ?.map((q) => BattleQuestion.fromMap(q))
              .toList() ??
          [],
      difficulty: BattleDifficulty.values.firstWhere(
        (e) => e.name == map['difficulty'],
        orElse: () => BattleDifficulty.medium,
      ),
      isTimed: map['isTimed'] ?? false,
      timeLimit: map['timeLimit'],
      showHints: map['showHints'] ?? true,
      showExplanations: map['showExplanations'] ?? true,
      currentQuestionIndex: map['currentQuestionIndex'] ?? 0,
      answers: List<String>.from(map['answers'] ?? []),
      startTime: (map['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (map['endTime'] as Timestamp?)?.toDate(),
      status: PracticeStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => PracticeStatus.active,
      ),
      result:
          map['result'] != null ? PracticeResult.fromMap(map['result']) : null,
    );
  }
  final String id;
  final String userId;
  final List<String> materialIds;
  final List<BattleQuestion> questions;
  final BattleDifficulty difficulty;
  final bool isTimed;
  final int? timeLimit;
  final bool showHints;
  final bool showExplanations;
  final int currentQuestionIndex;
  final List<String> answers;
  final DateTime startTime;
  final DateTime? endTime;
  final PracticeStatus status;
  final PracticeResult? result;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'materialIds': materialIds,
      'questions': questions.map((q) => q.toMap()).toList(),
      'difficulty': difficulty.name,
      'isTimed': isTimed,
      'timeLimit': timeLimit,
      'showHints': showHints,
      'showExplanations': showExplanations,
      'currentQuestionIndex': currentQuestionIndex,
      'answers': answers,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'status': status.name,
      'result': result?.toMap(),
    };
  }

  PracticeSession copyWith({
    String? id,
    String? userId,
    List<String>? materialIds,
    List<BattleQuestion>? questions,
    BattleDifficulty? difficulty,
    bool? isTimed,
    int? timeLimit,
    bool? showHints,
    bool? showExplanations,
    int? currentQuestionIndex,
    List<String>? answers,
    DateTime? startTime,
    DateTime? endTime,
    PracticeStatus? status,
    PracticeResult? result,
  }) {
    return PracticeSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      materialIds: materialIds ?? this.materialIds,
      questions: questions ?? this.questions,
      difficulty: difficulty ?? this.difficulty,
      isTimed: isTimed ?? this.isTimed,
      timeLimit: timeLimit ?? this.timeLimit,
      showHints: showHints ?? this.showHints,
      showExplanations: showExplanations ?? this.showExplanations,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      answers: answers ?? this.answers,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      result: result ?? this.result,
    );
  }

  // Getters
  bool get isComplete => status == PracticeStatus.completed;
  bool get isActive => status == PracticeStatus.active;
  BattleQuestion? get currentQuestion {
    if (currentQuestionIndex >= questions.length) return null;
    return questions[currentQuestionIndex];
  }

  int get progress => currentQuestionIndex;
  int get totalQuestions => questions.length;
  double get progressPercentage => questions.isNotEmpty
      ? (currentQuestionIndex / questions.length) * 100
      : 0.0;
}

class PracticeResult {
  const PracticeResult({
    required this.sessionId,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.percentage,
    required this.duration,
    required this.questionResults,
    required this.completedAt,
  });

  factory PracticeResult.fromMap(Map<String, dynamic> map) {
    return PracticeResult(
      sessionId: map['sessionId'] ?? '',
      totalQuestions: map['totalQuestions'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      percentage: (map['percentage'] ?? 0.0).toDouble(),
      duration: Duration(seconds: map['duration'] ?? 0),
      questionResults: (map['questionResults'] as List<dynamic>?)
              ?.map((r) => QuestionResult.fromMap(r))
              .toList() ??
          [],
      completedAt:
          (map['completedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
  final String sessionId;
  final int totalQuestions;
  final int correctAnswers;
  final double percentage;
  final Duration duration;
  final List<QuestionResult> questionResults;
  final DateTime completedAt;

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'totalQuestions': totalQuestions,
      'correctAnswers': correctAnswers,
      'percentage': percentage,
      'duration': duration.inSeconds,
      'questionResults': questionResults.map((r) => r.toMap()).toList(),
      'completedAt': Timestamp.fromDate(completedAt),
    };
  }
}

class QuestionResult {
  const QuestionResult({
    required this.question,
    required this.userAnswer,
    required this.isCorrect,
    required this.timeSpent,
  });

  factory QuestionResult.fromMap(Map<String, dynamic> map) {
    return QuestionResult(
      question: BattleQuestion.fromMap(map['question']),
      userAnswer: map['userAnswer'] ?? '',
      isCorrect: map['isCorrect'] ?? false,
      timeSpent: map['timeSpent'] ?? 0,
    );
  }
  final BattleQuestion question;
  final String userAnswer;
  final bool isCorrect;
  final int timeSpent;

  Map<String, dynamic> toMap() {
    return {
      'question': question.toMap(),
      'userAnswer': userAnswer,
      'isCorrect': isCorrect,
      'timeSpent': timeSpent,
    };
  }
}
