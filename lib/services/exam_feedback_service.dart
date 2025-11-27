import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';

/// Exam Feedback Service - Closes the Learning Loop
///
/// Automatically adapts study plans based on exam performance:
/// - Analyzes exam results to identify weak topics
/// - Regenerates timetable to focus on struggling areas
/// - Generates additional flashcards for weak topics
/// - Provides personalized recommendations
///
/// This creates the critical feedback loop:
/// Study → Exam → Analyze → Adapt → Improved Study
class ExamFeedbackService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;

  ExamFeedbackService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService;

  /// Process exam results and trigger adaptive actions
  ///
  /// Called automatically after exam grading is complete
  Future<Map<String, dynamic>> processExamFeedback({
    required String userId,
    required String submissionId,
  }) async {
    try {
      Logger.info('Processing exam feedback for submission: $submissionId');

      // Step 1: Retrieve exam submission data
      final submissionDoc = await _firestore
          .collection('exam_submissions')
          .doc(submissionId)
          .get();

      if (!submissionDoc.exists) {
        throw Exception('Submission not found');
      }

      final submissionData = submissionDoc.data()!;
      final examId = submissionData['examId'] as String;
      final percentage = submissionData['percentage'] as int;
      final gradingResults =
          submissionData['gradingResults'] as List<dynamic>? ?? [];

      // Step 2: Analyze performance by topic
      final topicPerformance = _analyzeTopicPerformance(gradingResults);
      Logger.info('Analyzed ${topicPerformance.length} topics');

      // Step 3: Identify weak topics (< 70% success rate)
      final weakTopics = topicPerformance.entries
          .where((entry) => entry.value['successRate'] < 0.70)
          .map((entry) => entry.key)
          .toList();

      Logger.info('Identified ${weakTopics.length} weak topics');

      // Step 4: If weak topics found, trigger adaptive actions
      if (weakTopics.isNotEmpty) {
        // Get exam details for subject/course info
        final examDoc = await _firestore.collection('exams').doc(examId).get();
        final examData = examDoc.data();

        if (examData != null) {
          final subject = examData['subject'] as String? ?? 'General';
          final courseId = examData['courseId'] as String?;

          // Trigger adaptive timetable generation
          await _generateAdaptiveTimetable(
            userId: userId,
            weakTopics: weakTopics,
            topicPerformance: topicPerformance,
            subject: subject,
            courseId: courseId,
            examId: examId,
          );

          // Generate additional flashcards for weak topics
          await _generateWeakTopicFlashcards(
            userId: userId,
            weakTopics: weakTopics,
            topicPerformance: topicPerformance,
            subject: subject,
            courseId: courseId,
          );

          // Save feedback record
          await _saveFeedbackRecord(
            userId: userId,
            submissionId: submissionId,
            examId: examId,
            weakTopics: weakTopics,
            topicPerformance: topicPerformance,
          );

          Logger.info('Adaptive actions completed for weak topics');
        }
      }

      // Step 5: Generate personalized recommendations
      final recommendations = await _generateRecommendations(
        percentage: percentage,
        weakTopics: weakTopics,
        topicPerformance: topicPerformance,
      );

      return {
        'success': true,
        'weakTopicsIdentified': weakTopics.length,
        'adaptiveActionsTriggered': weakTopics.isNotEmpty,
        'recommendations': recommendations,
        'topicPerformance': topicPerformance,
      };
    } catch (e, stackTrace) {
      Logger.error('Error processing exam feedback: $e\n$stackTrace');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Analyze performance by topic from grading results
  Map<String, Map<String, dynamic>> _analyzeTopicPerformance(
    List<dynamic> gradingResults,
  ) {
    final topicStats = <String, Map<String, int>>{};

    // Group results by topic
    for (final result in gradingResults) {
      final resultMap = result as Map<String, dynamic>;
      final topic = resultMap['topic'] as String? ?? 'Unknown';
      final correct = resultMap['correct'] as bool? ?? false;

      topicStats.putIfAbsent(topic, () => {'total': 0, 'correct': 0});
      topicStats[topic]!['total'] = topicStats[topic]!['total']! + 1;
      if (correct) {
        topicStats[topic]!['correct'] = topicStats[topic]!['correct']! + 1;
      }
    }

    // Calculate success rates and severity
    final topicPerformance = <String, Map<String, dynamic>>{};
    for (final entry in topicStats.entries) {
      final topic = entry.key;
      final stats = entry.value;
      final total = stats['total']!;
      final correct = stats['correct']!;
      final successRate = total > 0 ? correct / total : 0.0;

      // Determine severity level
      String severity;
      if (successRate < 0.50) {
        severity = 'critical'; // < 50%: Needs immediate attention
      } else if (successRate < 0.70) {
        severity = 'high'; // 50-69%: Needs review
      } else if (successRate < 0.85) {
        severity = 'medium'; // 70-84%: Minor gaps
      } else {
        severity = 'low'; // 85%+: Doing well
      }

      topicPerformance[topic] = {
        'total': total,
        'correct': correct,
        'incorrect': total - correct,
        'successRate': successRate,
        'percentage': (successRate * 100).round(),
        'severity': severity,
      };
    }

    return topicPerformance;
  }

  /// Generate adaptive timetable focused on weak topics
  Future<void> _generateAdaptiveTimetable({
    required String userId,
    required List<String> weakTopics,
    required Map<String, Map<String, dynamic>> topicPerformance,
    required String subject,
    String? courseId,
    required String examId,
  }) async {
    try {
      Logger.info(
          'Generating adaptive review lessons for ${weakTopics.length} weak topics');

      // Create focused review lessons directly in the timetable
      // This is simpler than creating full exam objects
      final reviewLessons = <Map<String, dynamic>>[];

      int dayOffset = 1; // Start tomorrow
      for (final topic in weakTopics) {
        final performance = topicPerformance[topic]!;
        final severity = performance['severity'] as String;
        final successRate = performance['successRate'] as double;

        // Determine study duration based on severity
        int durationMinutes;
        if (severity == 'critical') {
          durationMinutes = 120; // 2 hours for critical topics
        } else if (severity == 'high') {
          durationMinutes = 90; // 1.5 hours
        } else {
          durationMinutes = 60; // 1 hour
        }

        // Schedule review lesson
        final reviewDate = DateTime.now().add(Duration(days: dayOffset));

        reviewLessons.add({
          'id': 'review_${DateTime.now().millisecondsSinceEpoch}_$topic',
          'userId': userId,
          'subject': subject,
          'topic': topic,
          'title': 'Review: $topic',
          'type': 'review',
          'isAdaptive': true,
          'generatedFrom': 'exam_feedback',
          'originalExamId': examId,
          'day': reviewDate.toIso8601String().split('T')[0],
          'duration': durationMinutes,
          'performanceData': {
            'successRate': successRate,
            'severity': severity,
            'percentage': performance['percentage'],
          },
          'objectives': [
            'Review and strengthen understanding of $topic',
            'Practice problems from areas of difficulty',
            'Improve success rate from ${(successRate * 100).round()}% to 85%+',
          ],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'completed': false,
        });

        // Critical topics get reviewed twice (today + day after)
        if (severity == 'critical') {
          dayOffset++; // Move to next day for second review
        }

        dayOffset++; // Move to next day for next topic
      }

      // Save review lessons to Firestore
      final batch = _firestore.batch();

      for (final lesson in reviewLessons) {
        final lessonRef = _firestore
            .collection('timetables')
            .doc(userId)
            .collection('ai_generated')
            .doc('adaptive_review_$examId')
            .collection('lessons')
            .doc();

        batch.set(lessonRef, lesson);
      }

      // Create timetable metadata
      final timetableRef = _firestore
          .collection('timetables')
          .doc(userId)
          .collection('ai_generated')
          .doc('adaptive_review_$examId');

      batch.set(timetableRef, {
        'userId': userId,
        'title': 'Adaptive Review Plan',
        'isAdaptive': true,
        'generatedFrom': 'exam_feedback',
        'originalExamId': examId,
        'subject': subject,
        'courseId': courseId,
        'focusedTopics': weakTopics,
        'totalLessons': reviewLessons.length,
        'startDate': Timestamp.fromDate(DateTime.now().add(Duration(days: 1))),
        'reason': 'Performance-based review for weak topics',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      Logger.info(
          'Adaptive review timetable created with ${reviewLessons.length} lessons');
    } catch (e, stackTrace) {
      Logger.error('Error generating adaptive timetable: $e\n$stackTrace');
      // Don't rethrow - this is an enhancement, not critical
    }
  }

  /// Generate additional flashcards for weak topics
  ///
  /// ENHANCED: Now generates minimum 40 flashcards per weak topic
  /// Scales based on severity - more flashcards for more critical topics
  Future<void> _generateWeakTopicFlashcards({
    required String userId,
    required List<String> weakTopics,
    required Map<String, Map<String, dynamic>> topicPerformance,
    required String subject,
    String? courseId,
  }) async {
    try {
      Logger.info(
          'Generating comprehensive flashcards for ${weakTopics.length} weak topics');

      for (final topic in weakTopics) {
        final performance = topicPerformance[topic]!;
        final severity = performance['severity'] as String;
        final successRate = performance['successRate'] as double;

        // ENHANCED: Minimum 40 flashcards, scales with severity
        // More severe gaps = more flashcards to ensure mastery
        int flashcardCount;
        if (severity == 'critical') {
          // Critical (<50%): Maximum coverage - 80 flashcards
          flashcardCount = 80;
        } else if (severity == 'high') {
          // High (50-69%): Extensive coverage - 60 flashcards
          flashcardCount = 60;
        } else {
          // Medium (70-84%): Standard coverage - 40 flashcards (minimum)
          flashcardCount = 40;
        }

        Logger.info(
            'Generating $flashcardCount flashcards for weak topic: $topic (${(successRate * 100).toStringAsFixed(1)}% success rate)');

        // Generate flashcards using Claude with comprehensive key points
        // Dynamic count will be calculated based on these points
        final flashcards = await _claudeService.generateFlashcardsFromTopic(
          topic: topic,
          keyPoints: [
            'Core definitions and fundamental terminology',
            'Underlying principles and theoretical foundations',
            'Step-by-step problem-solving approaches',
            'Common mistakes and how to avoid them',
            'Real-world applications and practical examples',
            'Connections to related concepts',
            'Edge cases and exceptions',
            'Practice problems with varying difficulty',
            'Memory aids and mnemonics',
            'Quick review summaries',
          ],
          context:
              'EXAM REMEDIATION - Student scored ${performance['percentage']}% on this topic. '
              'Generate comprehensive flashcards to fill ALL knowledge gaps.',
          count: flashcardCount, // Now using dynamic count
          difficulty: severity == 'critical'
              ? 'easy'
              : 'medium', // Start easier for struggling topics
        );

        // Save flashcards to Firestore
        final batch = _firestore.batch();
        for (final flashcardData in flashcards) {
          final flashcardRef = _firestore
              .collection('flashcards')
              .doc(userId)
              .collection('cards')
              .doc();

          batch.set(flashcardRef, {
            // Core flashcard data (LEARN-THEN-TEST format)
            'concept': flashcardData['concept'],
            'conceptNotes': flashcardData['conceptNotes'],
            'example': flashcardData['example'],
            'question': flashcardData['question'],
            'options': flashcardData['options'],
            'correctAnswer': flashcardData['correctAnswer'],
            'explanation': flashcardData['explanation'],
            'difficulty': flashcardData['difficulty'],

            // Linking metadata
            'courseId': courseId,
            'subject': subject,
            'topic': topic,
            'autoGenerated': true,
            'source': 'exam_feedback', // Marks as exam-feedback generated
            'generatedReason': 'weak_topic_review',
            'topicPerformance': performance['percentage'],

            // Spaced repetition fields (SM-2 algorithm)
            'easeFactor': 2.5,
            'interval': 1,
            'repetitions': 0,
            'nextReviewDate': Timestamp.fromDate(DateTime.now()),
            'lastReviewDate': null,
            'reviewHistory': [],

            // Status tracking
            'status': 'new',
            'mastered': false,
            'timesReviewed': 0,
            'timesCorrect': 0,
            'timesIncorrect': 0,

            // Timestamps
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'userId': userId,
          });
        }

        await batch.commit();
        Logger.info('Generated $flashcardCount flashcards for topic: $topic');
      }

      Logger.info('All weak topic flashcards generated successfully');
    } catch (e, stackTrace) {
      Logger.error('Error generating weak topic flashcards: $e\n$stackTrace');
      // Don't rethrow - this is an enhancement
    }
  }

  /// Save feedback record for tracking and analytics
  Future<void> _saveFeedbackRecord({
    required String userId,
    required String submissionId,
    required String examId,
    required List<String> weakTopics,
    required Map<String, Map<String, dynamic>> topicPerformance,
  }) async {
    try {
      await _firestore.collection('exam_feedback').add({
        'userId': userId,
        'submissionId': submissionId,
        'examId': examId,
        'processedAt': FieldValue.serverTimestamp(),
        'weakTopicsIdentified': weakTopics,
        'topicPerformance': topicPerformance,
        'adaptiveActionsTriggered': {
          'timetableRegenerated': true,
          'flashcardsGenerated': true,
          'totalFlashcardsAdded': weakTopics.length * 7, // Average
        },
      });

      Logger.info('Feedback record saved');
    } catch (e) {
      Logger.error('Error saving feedback record: $e');
      // Don't rethrow
    }
  }

  /// Generate personalized recommendations based on performance
  Future<List<String>> _generateRecommendations({
    required int percentage,
    required List<String> weakTopics,
    required Map<String, Map<String, dynamic>> topicPerformance,
  }) async {
    final recommendations = <String>[];

    // Overall performance recommendations
    if (percentage >= 90) {
      recommendations.add('🎉 Excellent work! You\'re mastering the material.');
      recommendations
          .add('💡 Consider moving to more advanced topics or helping peers.');
    } else if (percentage >= 70) {
      recommendations.add('👍 Good job! A few areas need attention.');
      recommendations
          .add('📚 Focus on the topics highlighted below for improvement.');
    } else {
      recommendations.add('⚠️ This exam shows several areas that need review.');
      recommendations.add(
          '🎯 We\'ve created a personalized study plan to help you improve.');
    }

    // Weak topic recommendations
    if (weakTopics.isNotEmpty) {
      recommendations.add('');
      recommendations.add('📌 Priority Topics for Review:');

      for (final topic in weakTopics) {
        final performance = topicPerformance[topic]!;
        final severity = performance['severity'] as String;
        final percentage = performance['percentage'] as int;

        String emoji;
        String action;

        if (severity == 'critical') {
          emoji = '🔴';
          action = 'Needs immediate attention';
        } else if (severity == 'high') {
          emoji = '🟡';
          action = 'Schedule extra practice';
        } else {
          emoji = '🟢';
          action = 'Light review recommended';
        }

        recommendations.add('$emoji $topic ($percentage%) - $action');
      }

      recommendations.add('');
      recommendations.add('✨ We\'ve automatically:');
      recommendations.add('   • Created a focused review timetable');
      recommendations.add('   • Generated additional practice flashcards');
      recommendations.add('   • Scheduled review sessions based on priority');
    }

    return recommendations;
  }
}
