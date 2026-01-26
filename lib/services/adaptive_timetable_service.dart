import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'spaced_repetition_service.dart';

/// Adaptive Timetable Service - Performance-Based Timetable Adaptation
///
/// Dynamically adjusts timetables based on actual student performance:
/// - Reduces time for mastered topics (>85% accuracy)
/// - Adds time for struggling topics (<70% accuracy)
/// - Optimizes learning path efficiency
/// - Provides transparent adjustment history
///
/// Supports TWO paths:
/// 1. Lesson-based (AI-generated courses) - queries by lessonId
/// 2. Subject-based (imported/manual flashcards) - queries by subjectId
///
/// This creates a truly adaptive learning experience where the timetable
/// evolves with the student's progress, maximizing efficiency.
class AdaptiveTimetableService {
  final FirebaseFirestore _firestore;

  AdaptiveTimetableService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Analyze performance and adapt timetable
  ///
  /// This is the main entry point - call this after lesson completion
  /// or on a schedule (e.g., weekly) to keep timetable optimized.
  Future<TimetableAdaptationResult> adaptTimetable({
    required String userId,
    required String timetableId,
    bool applyChanges = true,
  }) async {
    try {
      Logger.info('Starting timetable adaptation for user: $userId');

      // Step 1: Analyze flashcard performance by topic
      final performanceAnalysis = await _analyzeTopicPerformance(
        userId: userId,
        timetableId: timetableId,
      );

      Logger.info(
          'Performance analysis complete: ${performanceAnalysis.length} topics analyzed');

      // Step 2: Determine adjustments needed
      final adjustments = _calculateAdjustments(performanceAnalysis);

      Logger.info(
          'Adjustments calculated: ${adjustments.length} adjustments needed');

      // Step 3: Apply adjustments if requested
      if (applyChanges && adjustments.isNotEmpty) {
        await _applyAdjustments(
          userId: userId,
          timetableId: timetableId,
          adjustments: adjustments,
        );

        // Record adjustment history
        await _recordAdaptationHistory(
          userId: userId,
          timetableId: timetableId,
          adjustments: adjustments,
        );

        Logger.info('Adjustments applied successfully');
      }

      // Calculate impact statistics
      final impact = _calculateImpact(adjustments);

      return TimetableAdaptationResult(
        totalTopicsAnalyzed: performanceAnalysis.length,
        adjustmentsMade: adjustments,
        totalTimeReduced: impact['timeReduced'] as Duration,
        totalTimeAdded: impact['timeAdded'] as Duration,
        netTimeChange: impact['netChange'] as Duration,
        masteredTopics: performanceAnalysis
            .where((p) => p.accuracyRate >= 0.85)
            .map((p) => p.topic)
            .toList(),
        strugglingTopics: performanceAnalysis
            .where((p) => p.accuracyRate < 0.70)
            .map((p) => p.topic)
            .toList(),
        appliedChanges: applyChanges,
        timestamp: DateTime.now(),
      );
    } catch (e, stackTrace) {
      Logger.error('Error adapting timetable: $e', null, e, stackTrace);
      rethrow;
    }
  }

  // ==========================================================================
  // SUBJECT-BASED ADAPTATION (For imported/manual flashcards)
  // ==========================================================================

  /// Adapt timetable based on SUBJECT performance (for imported flashcards)
  ///
  /// This is the parallel entry point for subject-based flashcards that don't
  /// have a lessonId (e.g., imported from Anki, Quizlet, CSV, or manually created).
  /// Uses the same mathematical formulas as lesson-based adaptation.
  Future<TimetableAdaptationResult> adaptSubjectTimetable({
    required String userId,
    required String subjectId,
    bool applyChanges = true,
  }) async {
    try {
      Logger.info(
          'Starting subject-based timetable adaptation for subject: $subjectId');

      // Step 1: Analyze flashcard performance for this subject
      final performanceAnalysis = await _analyzeSubjectPerformance(
        userId: userId,
        subjectId: subjectId,
      );

      if (performanceAnalysis == null) {
        Logger.warning('No performance data available for subject $subjectId');
        return TimetableAdaptationResult(
          totalTopicsAnalyzed: 0,
          adjustmentsMade: [],
          totalTimeReduced: Duration.zero,
          totalTimeAdded: Duration.zero,
          netTimeChange: Duration.zero,
          masteredTopics: [],
          strugglingTopics: [],
          appliedChanges: false,
          timestamp: DateTime.now(),
        );
      }

      Logger.info(
          'Subject performance analysis complete: ${performanceAnalysis.topic}');

      // Step 2: Calculate adjustments
      final adjustments = _calculateAdjustments([performanceAnalysis]);

      Logger.info(
          'Subject adjustments calculated: ${adjustments.length} adjustments needed');

      // Step 3: Apply adjustments to subject timetable entries
      if (applyChanges && adjustments.isNotEmpty) {
        await _applySubjectAdjustments(
          userId: userId,
          subjectId: subjectId,
          adjustments: adjustments,
        );

        // Record adjustment history
        await _recordSubjectAdaptationHistory(
          userId: userId,
          subjectId: subjectId,
          adjustments: adjustments,
        );

        Logger.info('Subject adjustments applied successfully');
      }

      // Calculate impact statistics
      final impact = _calculateImpact(adjustments);

      return TimetableAdaptationResult(
        totalTopicsAnalyzed: 1,
        adjustmentsMade: adjustments,
        totalTimeReduced: impact['timeReduced'] as Duration,
        totalTimeAdded: impact['timeAdded'] as Duration,
        netTimeChange: impact['netChange'] as Duration,
        masteredTopics: performanceAnalysis.accuracyRate >= 0.85
            ? [performanceAnalysis.topic]
            : [],
        strugglingTopics: performanceAnalysis.accuracyRate < 0.70
            ? [performanceAnalysis.topic]
            : [],
        appliedChanges: applyChanges,
        timestamp: DateTime.now(),
      );
    } catch (e, stackTrace) {
      Logger.error('Error adapting subject timetable: $e', null, e, stackTrace);
      rethrow;
    }
  }

  /// Analyze flashcard performance for a SUBJECT (imported/manual cards)
  Future<TopicPerformance?> _analyzeSubjectPerformance({
    required String userId,
    required String subjectId,
  }) async {
    // Get the subject info
    final subjectDoc =
        await _firestore.collection('subjects').doc(subjectId).get();

    if (!subjectDoc.exists) {
      Logger.warning('Subject $subjectId not found');
      return null;
    }

    final subjectData = subjectDoc.data()!;
    final subjectName = subjectData['name'] as String? ?? 'Unknown Subject';

    // Get current study time from timetable entries for this subject
    final timetableQuery = await _firestore
        .collection('timetables')
        .where('userId', isEqualTo: userId)
        .where('subjectId', isEqualTo: subjectId)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    int currentStudyTimeMinutes = 45; // Default
    if (timetableQuery.docs.isNotEmpty) {
      final timetableData = timetableQuery.docs.first.data();
      currentStudyTimeMinutes = timetableData['durationMinutes'] as int? ?? 45;
    }

    // Query all flashcards for this subject (user-nested collection)
    final flashcardsSnapshot = await _firestore
        .collection('flashcards')
        .doc(userId)
        .collection('cards')
        .where('subjectId', isEqualTo: subjectId)
        .get();

    if (flashcardsSnapshot.docs.isEmpty) {
      Logger.warning('No flashcards found for subject $subjectId');
      return null;
    }

    // Calculate performance metrics
    int totalAttempts = 0;
    int correctAttempts = 0;
    int totalCards = flashcardsSnapshot.docs.length;
    double avgConfidence = 0.0;

    for (final flashcardDoc in flashcardsSnapshot.docs) {
      final flashcardData = flashcardDoc.data();
      final attempts = flashcardData['attemptsCount'] as int? ?? 0;
      final correct = flashcardData['correctCount'] as int? ?? 0;
      final confidence = flashcardData['confidence'] as int? ?? 3;

      totalAttempts += attempts;
      correctAttempts += correct;
      avgConfidence += confidence;
    }

    if (totalAttempts == 0) {
      Logger.warning('No attempts yet for subject $subjectId');
      return null;
    }

    avgConfidence = avgConfidence / totalCards;
    final accuracyRate = correctAttempts / totalAttempts;
    final avgAttemptsPerCard = totalAttempts / totalCards;

    // Determine mastery level
    String masteryLevel;
    if (accuracyRate >= 0.85) {
      masteryLevel = 'mastered'; // >85%
    } else if (accuracyRate >= 0.70) {
      masteryLevel = 'proficient'; // 70-85%
    } else if (accuracyRate >= 0.50) {
      masteryLevel = 'developing'; // 50-70%
    } else {
      masteryLevel = 'struggling'; // <50%
    }

    return TopicPerformance(
      lessonId: '', // No lessonId for subject-based
      subjectId: subjectId,
      topic: subjectName,
      accuracyRate: accuracyRate,
      avgAttemptsPerCard: avgAttemptsPerCard,
      avgConfidence: avgConfidence,
      totalCards: totalCards,
      totalAttempts: totalAttempts,
      correctAttempts: correctAttempts,
      masteryLevel: masteryLevel,
      currentStudyTimeMinutes: currentStudyTimeMinutes,
    );
  }

  /// Apply adjustments to SUBJECT timetable entries
  Future<void> _applySubjectAdjustments({
    required String userId,
    required String subjectId,
    required List<TimetableAdjustment> adjustments,
  }) async {
    if (adjustments.isEmpty) return;

    final adjustment = adjustments.first;
    final batch = _firestore.batch();

    // Find and update all timetable entries for this subject
    final timetableQuery = await _firestore
        .collection('timetables')
        .where('userId', isEqualTo: userId)
        .where('subjectId', isEqualTo: subjectId)
        .where('isActive', isEqualTo: true)
        .get();

    for (final doc in timetableQuery.docs) {
      batch.update(doc.reference, {
        'durationMinutes': adjustment.newTimeMinutes,
        'adaptedAt': FieldValue.serverTimestamp(),
        'adaptationReason': adjustment.reason,
        'originalDurationMinutes': adjustment.currentTimeMinutes,
      });
    }

    // Update subject mastery level
    final subjectRef = _firestore.collection('subjects').doc(subjectId);
    batch.update(subjectRef, {
      'masteryLevel': adjustment.accuracyRate,
      'lastAdaptedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Record subject adaptation history
  Future<void> _recordSubjectAdaptationHistory({
    required String userId,
    required String subjectId,
    required List<TimetableAdjustment> adjustments,
  }) async {
    final historyRef = _firestore
        .collection('subjects')
        .doc(subjectId)
        .collection('adaptation_history')
        .doc();

    final impact = _calculateImpact(adjustments);

    await historyRef.set({
      'timestamp': FieldValue.serverTimestamp(),
      'userId': userId,
      'subjectId': subjectId,
      'adjustments': adjustments
          .map((adj) => {
                'subjectId': adj.subjectId,
                'topic': adj.topic,
                'action': adj.action,
                'reason': adj.reason,
                'currentTimeMinutes': adj.currentTimeMinutes,
                'newTimeMinutes': adj.newTimeMinutes,
                'timeDeltaMinutes': adj.timeDeltaMinutes,
                'accuracyRate': adj.accuracyRate,
                'masteryLevel': adj.masteryLevel,
              })
          .toList(),
      'totalAdjustments': adjustments.length,
      'timeReducedMinutes': (impact['timeReduced'] as Duration).inMinutes,
      'timeAddedMinutes': (impact['timeAdded'] as Duration).inMinutes,
      'netChangeMinutes': (impact['netChange'] as Duration).inMinutes,
    });
  }

  /// Get subject adaptation status (for imported flashcards)
  Future<AdaptationStatus> getSubjectAdaptationStatus({
    required String userId,
    required String subjectId,
  }) async {
    // Analyze current performance
    final performanceAnalysis = await _analyzeSubjectPerformance(
      userId: userId,
      subjectId: subjectId,
    );

    if (performanceAnalysis == null) {
      return AdaptationStatus(
        totalTopics: 0,
        masteredTopics: 0,
        proficientTopics: 0,
        strugglingTopics: 0,
        pendingAdjustments: 0,
        recommendedAction: 'No flashcards studied yet',
        lastAdaptedAt: null,
        potentialTimeSaved: Duration.zero,
        potentialTimeAdded: Duration.zero,
      );
    }

    // Calculate potential adjustments
    final adjustments = _calculateAdjustments([performanceAnalysis]);
    final impact = _calculateImpact(adjustments);

    // Get history
    final historySnapshot = await _firestore
        .collection('subjects')
        .doc(subjectId)
        .collection('adaptation_history')
        .orderBy('timestamp', descending: true)
        .limit(1)
        .get();

    final lastAdaptation = historySnapshot.docs.isNotEmpty
        ? historySnapshot.docs.first.data()['timestamp'] as Timestamp?
        : null;

    return AdaptationStatus(
      totalTopics: 1,
      masteredTopics: performanceAnalysis.accuracyRate >= 0.85 ? 1 : 0,
      proficientTopics: performanceAnalysis.accuracyRate >= 0.70 &&
              performanceAnalysis.accuracyRate < 0.85
          ? 1
          : 0,
      strugglingTopics: performanceAnalysis.accuracyRate < 0.70 ? 1 : 0,
      pendingAdjustments: adjustments.length,
      recommendedAction: adjustments.isEmpty
          ? 'Performance is optimal - no adjustments needed'
          : adjustments.first.action == 'reduce'
              ? 'Consider reducing study time - topic mastered!'
              : 'Consider adding study time - needs more practice',
      lastAdaptedAt: lastAdaptation?.toDate(),
      potentialTimeSaved: impact['timeReduced'] as Duration,
      potentialTimeAdded: impact['timeAdded'] as Duration,
    );
  }

  /// Adapt ALL subjects for a user (batch operation)
  /// Useful for running weekly optimization across all imported content
  Future<List<TimetableAdaptationResult>> adaptAllSubjects({
    required String userId,
    bool applyChanges = true,
  }) async {
    final results = <TimetableAdaptationResult>[];

    // Get all subjects for the user
    final subjectsSnapshot = await _firestore
        .collection('subjects')
        .where('userId', isEqualTo: userId)
        .get();

    Logger.info(
        'Adapting ${subjectsSnapshot.docs.length} subjects for user $userId');

    for (final subjectDoc in subjectsSnapshot.docs) {
      final result = await adaptSubjectTimetable(
        userId: userId,
        subjectId: subjectDoc.id,
        applyChanges: applyChanges,
      );
      results.add(result);
    }

    Logger.info('Completed adaptation for ${results.length} subjects');
    return results;
  }

  // ==========================================================================
  // LESSON-BASED ADAPTATION (Original methods for AI-generated courses)
  // ==========================================================================

  /// Analyze flashcard performance by topic
  Future<List<TopicPerformance>> _analyzeTopicPerformance({
    required String userId,
    required String timetableId,
  }) async {
    // Get all lessons in the timetable
    final lessonsSnapshot = await _firestore
        .collection('timetables')
        .doc(userId)
        .collection('ai_generated')
        .doc(timetableId)
        .collection('lessons')
        .get();

    final performances = <TopicPerformance>[];

    for (final lessonDoc in lessonsSnapshot.docs) {
      final lessonData = lessonDoc.data();
      final lessonId = lessonDoc.id;
      final topic = lessonData['topic'] as String? ?? 'Unknown';
      final studyTimeMinutes = lessonData['studyTimeMinutes'] as int? ?? 45;

      // Query flashcards for this lesson
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('lessonId', isEqualTo: lessonId)
          .get();

      if (flashcardsSnapshot.docs.isEmpty) {
        // No flashcards yet, skip this topic
        continue;
      }

      // Calculate performance metrics
      int totalAttempts = 0;
      int correctAttempts = 0;
      int totalCards = flashcardsSnapshot.docs.length;
      double avgConfidence = 0.0;

      for (final flashcardDoc in flashcardsSnapshot.docs) {
        final flashcardData = flashcardDoc.data();
        final attempts = flashcardData['attemptsCount'] as int? ?? 0;
        final correct = flashcardData['correctCount'] as int? ?? 0;
        final confidence = flashcardData['confidence'] as int? ?? 3;

        totalAttempts += attempts;
        correctAttempts += correct;
        avgConfidence += confidence;
      }

      if (totalAttempts == 0) {
        // No attempts yet, skip
        continue;
      }

      avgConfidence = avgConfidence / totalCards;
      final accuracyRate = correctAttempts / totalAttempts;
      final avgAttemptsPerCard = totalAttempts / totalCards;

      // Determine mastery level
      String masteryLevel;
      if (accuracyRate >= 0.85) {
        masteryLevel = 'mastered'; // >85%
      } else if (accuracyRate >= 0.70) {
        masteryLevel = 'proficient'; // 70-85%
      } else if (accuracyRate >= 0.50) {
        masteryLevel = 'developing'; // 50-70%
      } else {
        masteryLevel = 'struggling'; // <50%
      }

      performances.add(TopicPerformance(
        lessonId: lessonId,
        topic: topic,
        accuracyRate: accuracyRate,
        avgAttemptsPerCard: avgAttemptsPerCard,
        avgConfidence: avgConfidence,
        totalCards: totalCards,
        totalAttempts: totalAttempts,
        correctAttempts: correctAttempts,
        masteryLevel: masteryLevel,
        currentStudyTimeMinutes: studyTimeMinutes,
      ));
    }

    return performances;
  }

  /// Calculate adjustments needed based on performance
  /// Works for both lesson-based and subject-based performance data
  List<TimetableAdjustment> _calculateAdjustments(
    List<TopicPerformance> performances,
  ) {
    final adjustments = <TimetableAdjustment>[];

    for (final perf in performances) {
      if (perf.accuracyRate >= 0.85) {
        // MASTERED (>85%): Reduce time by 30%
        final timeReduction = (perf.currentStudyTimeMinutes * 0.3).round();
        final newTime = perf.currentStudyTimeMinutes - timeReduction;

        adjustments.add(TimetableAdjustment(
          lessonId: perf.lessonId,
          subjectId: perf.subjectId, // Include subjectId for subject-based
          topic: perf.topic,
          action: 'reduce',
          reason:
              'High mastery: ${(perf.accuracyRate * 100).toStringAsFixed(1)}% accuracy',
          currentTimeMinutes: perf.currentStudyTimeMinutes,
          newTimeMinutes: newTime,
          timeDeltaMinutes: -timeReduction,
          accuracyRate: perf.accuracyRate,
          masteryLevel: perf.masteryLevel,
        ));
      } else if (perf.accuracyRate < 0.70) {
        // STRUGGLING (<70%): Add 50% more time
        final timeAddition = (perf.currentStudyTimeMinutes * 0.5).round();
        final newTime = perf.currentStudyTimeMinutes + timeAddition;

        adjustments.add(TimetableAdjustment(
          lessonId: perf.lessonId,
          subjectId: perf.subjectId, // Include subjectId for subject-based
          topic: perf.topic,
          action: 'expand',
          reason:
              'Needs improvement: ${(perf.accuracyRate * 100).toStringAsFixed(1)}% accuracy',
          currentTimeMinutes: perf.currentStudyTimeMinutes,
          newTimeMinutes: newTime,
          timeDeltaMinutes: timeAddition,
          accuracyRate: perf.accuracyRate,
          masteryLevel: perf.masteryLevel,
        ));
      }
      // 70-85% is proficient, no adjustment needed
    }

    return adjustments;
  }

  /// Apply adjustments to timetable
  Future<void> _applyAdjustments({
    required String userId,
    required String timetableId,
    required List<TimetableAdjustment> adjustments,
  }) async {
    final batch = _firestore.batch();

    for (final adj in adjustments) {
      final lessonRef = _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc(timetableId)
          .collection('lessons')
          .doc(adj.lessonId);

      // Update lesson time
      batch.update(lessonRef, {
        'studyTimeMinutes': adj.newTimeMinutes,
        'adaptedAt': FieldValue.serverTimestamp(),
        'adaptationReason': adj.reason,
        'originalTimeMinutes': adj.currentTimeMinutes,
      });
    }

    // Update timetable metadata
    final timetableRef = _firestore
        .collection('timetables')
        .doc(userId)
        .collection('ai_generated')
        .doc(timetableId);

    batch.update(timetableRef, {
      'lastAdaptedAt': FieldValue.serverTimestamp(),
      'adaptationCount': FieldValue.increment(1),
      'totalAdjustments': FieldValue.increment(adjustments.length),
    });

    await batch.commit();
  }

  /// Record adaptation history for transparency
  Future<void> _recordAdaptationHistory({
    required String userId,
    required String timetableId,
    required List<TimetableAdjustment> adjustments,
  }) async {
    final historyRef = _firestore
        .collection('timetables')
        .doc(userId)
        .collection('ai_generated')
        .doc(timetableId)
        .collection('adaptation_history')
        .doc();

    final impact = _calculateImpact(adjustments);

    await historyRef.set({
      'timestamp': FieldValue.serverTimestamp(),
      'adjustments': adjustments
          .map((adj) => {
                'lessonId': adj.lessonId,
                'topic': adj.topic,
                'action': adj.action,
                'reason': adj.reason,
                'currentTimeMinutes': adj.currentTimeMinutes,
                'newTimeMinutes': adj.newTimeMinutes,
                'timeDeltaMinutes': adj.timeDeltaMinutes,
                'accuracyRate': adj.accuracyRate,
                'masteryLevel': adj.masteryLevel,
              })
          .toList(),
      'totalAdjustments': adjustments.length,
      'timeReducedMinutes': (impact['timeReduced'] as Duration).inMinutes,
      'timeAddedMinutes': (impact['timeAdded'] as Duration).inMinutes,
      'netChangeMinutes': (impact['netChange'] as Duration).inMinutes,
      'masteredTopics': adjustments.where((a) => a.action == 'reduce').length,
      'strugglingTopics': adjustments.where((a) => a.action == 'expand').length,
    });
  }

  /// Calculate impact of adjustments
  Map<String, dynamic> _calculateImpact(List<TimetableAdjustment> adjustments) {
    int timeReducedMinutes = 0;
    int timeAddedMinutes = 0;

    for (final adj in adjustments) {
      if (adj.timeDeltaMinutes < 0) {
        timeReducedMinutes += adj.timeDeltaMinutes.abs();
      } else {
        timeAddedMinutes += adj.timeDeltaMinutes;
      }
    }

    final netChangeMinutes = timeAddedMinutes - timeReducedMinutes;

    return {
      'timeReduced': Duration(minutes: timeReducedMinutes),
      'timeAdded': Duration(minutes: timeAddedMinutes),
      'netChange': Duration(minutes: netChangeMinutes),
    };
  }

  /// Get adaptation history for a timetable
  Future<List<Map<String, dynamic>>> getAdaptationHistory({
    required String userId,
    required String timetableId,
    int limit = 10,
  }) async {
    final historySnapshot = await _firestore
        .collection('timetables')
        .doc(userId)
        .collection('ai_generated')
        .doc(timetableId)
        .collection('adaptation_history')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return historySnapshot.docs.map((doc) => doc.data()).toList();
  }

  /// Get current adaptation status
  Future<AdaptationStatus> getAdaptationStatus({
    required String userId,
    required String timetableId,
  }) async {
    // Analyze current performance
    final performanceAnalysis = await _analyzeTopicPerformance(
      userId: userId,
      timetableId: timetableId,
    );

    // Calculate potential adjustments (without applying)
    final adjustments = _calculateAdjustments(performanceAnalysis);

    // Get history
    final history = await getAdaptationHistory(
      userId: userId,
      timetableId: timetableId,
      limit: 1,
    );

    final lastAdaptation =
        history.isNotEmpty ? history.first['timestamp'] as Timestamp : null;

    return AdaptationStatus(
      totalTopics: performanceAnalysis.length,
      masteredTopics:
          performanceAnalysis.where((p) => p.accuracyRate >= 0.85).length,
      proficientTopics: performanceAnalysis
          .where((p) => p.accuracyRate >= 0.70 && p.accuracyRate < 0.85)
          .length,
      strugglingTopics:
          performanceAnalysis.where((p) => p.accuracyRate < 0.70).length,
      pendingAdjustments: adjustments.length,
      recommendedAction: adjustments.isEmpty
          ? 'No adjustments needed - timetable is optimal'
          : 'Adjustments recommended - call adaptTimetable()',
      lastAdaptedAt: lastAdaptation?.toDate(),
      potentialTimeSaved:
          _calculateImpact(adjustments)['timeReduced'] as Duration,
      potentialTimeAdded:
          _calculateImpact(adjustments)['timeAdded'] as Duration,
    );
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

/// Topic performance metrics
/// Supports both lesson-based (AI courses) and subject-based (imported) flashcards
class TopicPerformance {
  final String
      lessonId; // For lesson-based flashcards (can be empty for subject-based)
  final String subjectId; // For subject-based flashcards (imported/manual)
  final String topic;
  final double accuracyRate; // 0.0 to 1.0
  final double avgAttemptsPerCard;
  final double avgConfidence; // 1-5 scale
  final int totalCards;
  final int totalAttempts;
  final int correctAttempts;
  final String masteryLevel; // mastered, proficient, developing, struggling
  final int currentStudyTimeMinutes;

  TopicPerformance({
    required this.lessonId,
    this.subjectId =
        '', // Optional for lesson-based, required for subject-based
    required this.topic,
    required this.accuracyRate,
    required this.avgAttemptsPerCard,
    required this.avgConfidence,
    required this.totalCards,
    required this.totalAttempts,
    required this.correctAttempts,
    required this.masteryLevel,
    required this.currentStudyTimeMinutes,
  });

  /// Check if this is a subject-based performance (imported/manual flashcards)
  bool get isSubjectBased => subjectId.isNotEmpty && lessonId.isEmpty;

  /// Check if this is a lesson-based performance (AI-generated courses)
  bool get isLessonBased => lessonId.isNotEmpty;
}

/// Timetable adjustment action
/// Supports both lesson-based and subject-based adjustments
class TimetableAdjustment {
  final String lessonId; // For lesson-based (can be empty for subject-based)
  final String subjectId; // For subject-based (imported/manual)
  final String topic;
  final String action; // 'reduce' or 'expand'
  final String reason;
  final int currentTimeMinutes;
  final int newTimeMinutes;
  final int timeDeltaMinutes; // Negative for reduction, positive for addition
  final double accuracyRate;
  final String masteryLevel;

  TimetableAdjustment({
    this.lessonId = '', // Optional for subject-based
    this.subjectId = '', // Optional for lesson-based
    required this.topic,
    required this.action,
    required this.reason,
    required this.currentTimeMinutes,
    required this.newTimeMinutes,
    required this.timeDeltaMinutes,
    required this.accuracyRate,
    required this.masteryLevel,
  });

  /// Check if this is a subject-based adjustment
  bool get isSubjectBased => subjectId.isNotEmpty && lessonId.isEmpty;

  /// Check if this is a lesson-based adjustment
  bool get isLessonBased => lessonId.isNotEmpty;
}

/// Result of timetable adaptation
class TimetableAdaptationResult {
  final int totalTopicsAnalyzed;
  final List<TimetableAdjustment> adjustmentsMade;
  final Duration totalTimeReduced;
  final Duration totalTimeAdded;
  final Duration netTimeChange;
  final List<String> masteredTopics;
  final List<String> strugglingTopics;
  final bool appliedChanges;
  final DateTime timestamp;

  TimetableAdaptationResult({
    required this.totalTopicsAnalyzed,
    required this.adjustmentsMade,
    required this.totalTimeReduced,
    required this.totalTimeAdded,
    required this.netTimeChange,
    required this.masteredTopics,
    required this.strugglingTopics,
    required this.appliedChanges,
    required this.timestamp,
  });

  /// Generate human-readable summary
  String getSummary() {
    final buffer = StringBuffer();
    buffer.writeln('📊 Timetable Adaptation Summary');
    buffer.writeln('');
    buffer.writeln('Analyzed: $totalTopicsAnalyzed topics');
    buffer.writeln('Adjustments: ${adjustmentsMade.length}');
    buffer.writeln('');

    if (masteredTopics.isNotEmpty) {
      buffer.writeln('✅ Mastered (${masteredTopics.length}):');
      for (final topic in masteredTopics) {
        buffer.writeln('  • $topic');
      }
      buffer.writeln('');
    }

    if (strugglingTopics.isNotEmpty) {
      buffer.writeln('⚠️ Need Focus (${strugglingTopics.length}):');
      for (final topic in strugglingTopics) {
        buffer.writeln('  • $topic');
      }
      buffer.writeln('');
    }

    buffer.writeln('⏱️ Time Impact:');
    buffer.writeln('  Reduced: ${totalTimeReduced.inMinutes} minutes');
    buffer.writeln('  Added: ${totalTimeAdded.inMinutes} minutes');
    buffer.writeln('  Net Change: ${netTimeChange.inMinutes} minutes');
    buffer.writeln('');

    if (netTimeChange.inMinutes < 0) {
      buffer.writeln(
          '🎉 You saved ${netTimeChange.inMinutes.abs()} minutes by mastering topics quickly!');
    } else if (netTimeChange.inMinutes > 0) {
      buffer.writeln(
          '📚 Added ${netTimeChange.inMinutes} minutes to struggling topics for better mastery.');
    } else {
      buffer.writeln('⚖️ Perfectly balanced - time reallocated efficiently.');
    }

    return buffer.toString();
  }
}

/// Current adaptation status
class AdaptationStatus {
  final int totalTopics;
  final int masteredTopics;
  final int proficientTopics;
  final int strugglingTopics;
  final int pendingAdjustments;
  final String recommendedAction;
  final DateTime? lastAdaptedAt;
  final Duration potentialTimeSaved;
  final Duration potentialTimeAdded;

  AdaptationStatus({
    required this.totalTopics,
    required this.masteredTopics,
    required this.proficientTopics,
    required this.strugglingTopics,
    required this.pendingAdjustments,
    required this.recommendedAction,
    this.lastAdaptedAt,
    required this.potentialTimeSaved,
    required this.potentialTimeAdded,
  });

  /// Get distribution summary
  String getDistributionSummary() {
    return '''
📊 Performance Distribution:
  ✅ Mastered (>85%): $masteredTopics topics
  ⭐ Proficient (70-85%): $proficientTopics topics
  ⚠️ Struggling (<70%): $strugglingTopics topics
  
📈 Pending Adjustments: $pendingAdjustments
💡 Recommendation: $recommendedAction

⏱️ Potential Impact:
  Time Saved: ${potentialTimeSaved.inMinutes} min
  Time Added: ${potentialTimeAdded.inMinutes} min
''';
  }
}

// =============================================================================
// PROACTIVE TRAJECTORY-BASED TIMETABLE ADAPTATION
// =============================================================================

extension ProactiveTimetableAdaptation on AdaptiveTimetableService {
  /// Proactively adapts timetable based on learning trajectory predictions
  /// This analyzes user's performance trend and adjusts schedule preemptively
  Future<ProactiveTimetableResult> adaptTimetableProactively({
    required String userId,
    required String timetableId,
    bool applyChanges = true,
  }) async {
    try {
      Logger.info(
          '🔮 Starting proactive timetable adaptation for user: $userId');

      // Step 1: Get learning trajectory from SpacedRepetitionService
      final spacedRepService = SpacedRepetitionService();
      final trajectory =
          await spacedRepService.analyzeLearningTrajectory(userId);

      Logger.info(
          '📈 Learning trajectory: ${trajectory.trend} (avg R: ${(trajectory.averageRetrievability * 100).toStringAsFixed(1)}%)');

      // Step 2: Get current timetable entries
      final timetableEntries = await _firestore
          .collection('timetables')
          .where('userId', isEqualTo: userId)
          .where('id', isEqualTo: timetableId)
          .get();

      if (timetableEntries.docs.isEmpty) {
        Logger.warning('No timetable entries found for $timetableId');
        return ProactiveTimetableResult(
          adaptationsApplied: 0,
          loadBalanced: false,
          consolidationsPerformed: 0,
          trajectory: trajectory.trend,
          recommendation: 'No timetable found',
        );
      }

      final timetableData = timetableEntries.docs.first.data();
      final lessons = (timetableData['lessons'] as List?) ?? [];

      int adaptations = 0;
      int consolidations = 0;
      bool loadBalanced = false;

      // Step 3: Apply trajectory-based adjustments
      if (trajectory.trend == 'declining' &&
          trajectory.averageRetrievability < 0.75) {
        // User is struggling - implement load balancing
        Logger.info('⚠️ Performance declining - implementing load balancing');
        loadBalanced = await _implementLoadBalancing(
          userId: userId,
          timetableId: timetableId,
          lessons: lessons,
          applyChanges: applyChanges,
        );
        if (loadBalanced) adaptations++;
      } else if (trajectory.trend == 'improving' &&
          trajectory.averageRetrievability > 0.85) {
        // User is excelling - consolidate lessons to save time
        Logger.info('🚀 Performance improving - consolidating lessons');
        consolidations = await _consolidateLessons(
          userId: userId,
          timetableId: timetableId,
          lessons: lessons,
          applyChanges: applyChanges,
        );
        adaptations += consolidations;
      } else {
        // Stable - apply standard reactive adaptation
        Logger.info('📊 Performance stable - applying standard adaptation');
        final result = await adaptTimetable(
          userId: userId,
          timetableId: timetableId,
          applyChanges: applyChanges,
        );
        adaptations += result.adjustmentsMade.length;
      }

      return ProactiveTimetableResult(
        adaptationsApplied: adaptations,
        loadBalanced: loadBalanced,
        consolidationsPerformed: consolidations,
        trajectory: trajectory.trend,
        recommendation: trajectory.recommendation,
      );
    } catch (e, stackTrace) {
      Logger.error(
          'Failed proactive timetable adaptation', null, e, stackTrace);
      return ProactiveTimetableResult(
        adaptationsApplied: 0,
        loadBalanced: false,
        consolidationsPerformed: 0,
        trajectory: 'error',
        recommendation: 'Failed to adapt timetable',
      );
    }
  }

  /// Implements load balancing when user is struggling
  /// Spreads content over more days with shorter sessions
  Future<bool> _implementLoadBalancing({
    required String userId,
    required String timetableId,
    required List<dynamic> lessons,
    required bool applyChanges,
  }) async {
    try {
      if (lessons.isEmpty) return false;

      // Calculate current daily load
      final dailyLoads = <DateTime, int>{};
      for (final lesson in lessons) {
        final scheduledDate = (lesson['scheduledDate'] as Timestamp?)?.toDate();
        final duration = lesson['estimatedDuration'] as int? ?? 45;

        if (scheduledDate != null) {
          final dayKey = DateTime(
              scheduledDate.year, scheduledDate.month, scheduledDate.day);
          dailyLoads[dayKey] = (dailyLoads[dayKey] ?? 0) + duration;
        }
      }

      // Find overloaded days (>3 hours)
      final overloadedDays =
          dailyLoads.entries.where((e) => e.value > 180).toList();

      if (overloadedDays.isEmpty) {
        Logger.info('No overloaded days detected');
        return false;
      }

      if (!applyChanges) {
        Logger.info('Would balance ${overloadedDays.length} overloaded days');
        return true;
      }

      // Redistribute lessons from overloaded days
      for (final overloadedDay in overloadedDays) {
        final dayLessons = lessons.where((lesson) {
          final date = (lesson['scheduledDate'] as Timestamp?)?.toDate();
          if (date == null) return false;
          final dayKey = DateTime(date.year, date.month, date.day);
          return dayKey == overloadedDay.key;
        }).toList();

        // Move half the lessons to next available lighter day
        final lessonsToMove = (dayLessons.length / 2).ceil();
        for (var i = 0; i < lessonsToMove; i++) {
          final lesson = dayLessons[i];
          final currentDate = (lesson['scheduledDate'] as Timestamp?)?.toDate();
          if (currentDate == null) continue;

          // Find next day with <2 hours load
          DateTime? targetDate;
          for (var offset = 1; offset <= 7; offset++) {
            final candidateDate = currentDate.add(Duration(days: offset));
            final dayKey = DateTime(
                candidateDate.year, candidateDate.month, candidateDate.day);
            final load = dailyLoads[dayKey] ?? 0;
            if (load < 120) {
              targetDate = candidateDate;
              break;
            }
          }

          if (targetDate != null) {
            lesson['scheduledDate'] = Timestamp.fromDate(targetDate);
            final duration = lesson['estimatedDuration'] as int? ?? 45;
            final dayKey =
                DateTime(targetDate.year, targetDate.month, targetDate.day);
            dailyLoads[dayKey] = (dailyLoads[dayKey] ?? 0) + duration;

            Logger.info(
                'Moved lesson to ${targetDate.toString().split(' ')[0]} for load balancing');
          }
        }
      }

      // Update timetable with redistributed lessons
      await _firestore
          .collection('timetables')
          .where('userId', isEqualTo: userId)
          .where('id', isEqualTo: timetableId)
          .limit(1)
          .get()
          .then((snapshot) {
        if (snapshot.docs.isNotEmpty) {
          snapshot.docs.first.reference.update({
            'lessons': lessons,
            'lastLoadBalanced': FieldValue.serverTimestamp(),
            'loadBalancingReason': 'User performance declining',
          });
        }
      });

      Logger.info(
          '✅ Load balancing complete - redistributed ${overloadedDays.length} days');
      return true;
    } catch (e, stackTrace) {
      Logger.error('Load balancing failed', null, e, stackTrace);
      return false;
    }
  }

  /// Consolidates lessons when user is excelling
  /// Combines related topics to save time
  Future<int> _consolidateLessons({
    required String userId,
    required String timetableId,
    required List<dynamic> lessons,
    required bool applyChanges,
  }) async {
    try {
      if (lessons.length < 2) return 0;

      // Group lessons by subject
      final subjectGroups = <String, List<dynamic>>{};
      for (final lesson in lessons) {
        final subject = lesson['subject'] as String? ?? 'general';
        subjectGroups.putIfAbsent(subject, () => []).add(lesson);
      }

      int consolidationCount = 0;

      // For each subject with multiple lessons, try to consolidate
      for (final entry in subjectGroups.entries) {
        if (entry.value.length < 2) continue;

        final subject = entry.key;
        final subjectLessons = entry.value
          ..sort((a, b) {
            final dateA =
                (a['scheduledDate'] as Timestamp?)?.toDate() ?? DateTime.now();
            final dateB =
                (b['scheduledDate'] as Timestamp?)?.toDate() ?? DateTime.now();
            return dateA.compareTo(dateB);
          });

        // Try to combine adjacent lessons (within 3 days)
        for (var i = 0; i < subjectLessons.length - 1; i++) {
          final lesson1 = subjectLessons[i];
          final lesson2 = subjectLessons[i + 1];

          final date1 = (lesson1['scheduledDate'] as Timestamp?)?.toDate();
          final date2 = (lesson2['scheduledDate'] as Timestamp?)?.toDate();

          if (date1 == null || date2 == null) continue;

          final dayDiff = date2.difference(date1).inDays;
          if (dayDiff <= 3 && dayDiff > 0) {
            if (applyChanges) {
              // Combine lesson2 into lesson1
              final duration1 = lesson1['estimatedDuration'] as int? ?? 45;
              final duration2 = lesson2['estimatedDuration'] as int? ?? 45;
              final combinedDuration =
                  (duration1 + duration2 * 0.7).round(); // 30% time savings

              lesson1['estimatedDuration'] = combinedDuration;
              lesson1['topic'] = '${lesson1['topic']} + ${lesson2['topic']}';
              lesson1['consolidated'] = true;

              // Mark lesson2 for removal
              lesson2['_remove'] = true;

              Logger.info('Consolidated $subject lessons: ${lesson1['topic']}');
              consolidationCount++;
            }
          }
        }
      }

      if (!applyChanges) {
        Logger.info('Would consolidate $consolidationCount lessons');
        return consolidationCount;
      }

      // Remove marked lessons and update timetable
      lessons.removeWhere((lesson) => lesson['_remove'] == true);

      await _firestore
          .collection('timetables')
          .where('userId', isEqualTo: userId)
          .where('id', isEqualTo: timetableId)
          .limit(1)
          .get()
          .then((snapshot) {
        if (snapshot.docs.isNotEmpty) {
          snapshot.docs.first.reference.update({
            'lessons': lessons,
            'lastConsolidated': FieldValue.serverTimestamp(),
            'consolidationReason': 'User performance excellent',
          });
        }
      });

      Logger.info(
          '✅ Consolidation complete - combined $consolidationCount lessons');
      return consolidationCount;
    } catch (e, stackTrace) {
      Logger.error('Lesson consolidation failed', null, e, stackTrace);
      return 0;
    }
  }
}

/// Result of proactive timetable adaptation
class ProactiveTimetableResult {
  final int adaptationsApplied;
  final bool loadBalanced;
  final int consolidationsPerformed;
  final String trajectory;
  final String recommendation;

  ProactiveTimetableResult({
    required this.adaptationsApplied,
    required this.loadBalanced,
    required this.consolidationsPerformed,
    required this.trajectory,
    required this.recommendation,
  });

  Map<String, dynamic> toJson() => {
        'adaptationsApplied': adaptationsApplied,
        'loadBalanced': loadBalanced,
        'consolidationsPerformed': consolidationsPerformed,
        'trajectory': trajectory,
        'recommendation': recommendation,
      };
}
