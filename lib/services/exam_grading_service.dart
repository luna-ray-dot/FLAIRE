import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../utils/logger.dart';
import 'ai/claude_service.dart';

/// Service for grading exams and generating result reports
///
/// Handles:
/// - Auto-grading (MC, fill-in, short answer with AI)
/// - Cheating detection and penalties
/// - PDF report generation
/// - Results distribution
class ExamGradingService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;

  ExamGradingService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService;

  /// Submit exam and grade it
  Future<Map<String, dynamic>> submitAndGradeExam({
    required String userId,
    required String examId,
    required Map<int, String> answers,
    required List<String> suspiciousActivities,
  }) async {
    try {
      Logger.info('Grading exam $examId for user $userId');

      // Step 1: Check for cheating
      final cheatingDetected = suspiciousActivities.length >= 3;

      if (cheatingDetected) {
        return await _handleCheating(
          userId: userId,
          examId: examId,
          suspiciousActivities: suspiciousActivities,
        );
      }

      // Step 2: Get exam questions
      final examDoc = await _firestore.collection('exams').doc(examId).get();
      if (!examDoc.exists) {
        throw Exception('Exam not found');
      }

      final examData = examDoc.data()!;
      final questions = examData['questions'] as List<dynamic>;

      // Step 3: Grade each question
      final gradingResults = <Map<String, dynamic>>[];
      int totalPoints = 0;
      int earnedPoints = 0;

      for (int i = 0; i < questions.length; i++) {
        final question = questions[i] as Map<String, dynamic>;
        final studentAnswer = answers[i] ?? '';

        final result = await _gradeQuestion(
          question: question,
          studentAnswer: studentAnswer,
        );

        gradingResults.add(result);
        totalPoints += (question['points'] as num?)?.toInt() ?? 5;
        earnedPoints += result['pointsEarned'] as int;
      }

      // Step 4: Calculate final score
      final percentage = (earnedPoints / totalPoints * 100).round();
      final passingScore = (examData['passingScore'] as num?)?.toInt() ?? 70;
      final passed = percentage >= passingScore;

      // Step 5: Identify failed sections for review
      final failedSections = _identifyFailedSections(gradingResults);

      // Step 6: Save submission
      final submissionId =
          'submission_${DateTime.now().millisecondsSinceEpoch}';
      final submissionData = {
        'submissionId': submissionId,
        'userId': userId,
        'examId': examId,
        'submittedAt': FieldValue.serverTimestamp(),
        'answers': answers,
        'gradingResults': gradingResults,
        'totalPoints': totalPoints,
        'earnedPoints': earnedPoints,
        'percentage': percentage,
        'passed': passed,
        'failedSections': failedSections,
        'suspiciousActivities': suspiciousActivities,
        'cheatingDetected': false,
        'status': 'graded', // graded, pending_release
        'resultsReleasedAt': null, // Will be set at 11:59 PM
      };

      await _firestore
          .collection('exam_submissions')
          .doc(submissionId)
          .set(submissionData);

      // Step 7: Generate PDF report (will be released later)
      await _generatePDFReport(
        userId: userId,
        submissionId: submissionId,
        examData: examData,
        submissionData: submissionData,
      );

      Logger.info(
        'Exam graded: $percentage% ($earnedPoints/$totalPoints points)',
      );

      return {
        'success': true,
        'submissionId': submissionId,
        'percentage': percentage,
        'passed': passed,
        'earnedPoints': earnedPoints,
        'totalPoints': totalPoints,
        'resultsAvailable': false, // Results held until release time
        'releaseTime': examData['resultsReleaseTime'],
      };
    } catch (e, stackTrace) {
      Logger.error('Error grading exam: $e\n$stackTrace');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Grade a single question
  Future<Map<String, dynamic>> _gradeQuestion({
    required Map<String, dynamic> question,
    required String studentAnswer,
  }) async {
    final questionType = question['type'] as String;
    final points = (question['points'] as num?)?.toInt() ?? 5;

    switch (questionType) {
      case 'multiple_choice':
        return _gradeMultipleChoice(question, studentAnswer, points);

      case 'fill_in_blank':
        return _gradeFillInBlank(question, studentAnswer, points);

      case 'short_answer':
        return await _gradeShortAnswer(question, studentAnswer, points);

      default:
        return {
          'questionType': questionType,
          'studentAnswer': studentAnswer,
          'pointsEarned': 0,
          'feedback': 'Unknown question type',
          'correct': false,
        };
    }
  }

  /// Grade multiple choice question
  Map<String, dynamic> _gradeMultipleChoice(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) {
    final correctAnswer = question['correctAnswer'] as String;
    final isCorrect = studentAnswer.trim().toUpperCase() ==
        correctAnswer.trim().toUpperCase();

    return {
      'questionType': 'multiple_choice',
      'question': question['question'],
      'studentAnswer': studentAnswer,
      'correctAnswer': correctAnswer,
      'pointsEarned': isCorrect ? points : 0,
      'feedback': isCorrect
          ? 'Correct! ${question['explanation']}'
          : 'Incorrect. ${question['explanation']}',
      'correct': isCorrect,
      'subject': question['subject'],
      'topic': question['topic'],
    };
  }

  /// Grade fill-in-blank question
  Map<String, dynamic> _gradeFillInBlank(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) {
    final correctAnswer = question['correctAnswer'] as String;
    final normalizedStudent = studentAnswer.trim().toLowerCase();
    final normalizedCorrect = correctAnswer.trim().toLowerCase();

    // Accept if answer contains the correct answer or is very similar
    final isCorrect = normalizedStudent == normalizedCorrect ||
        normalizedStudent.contains(normalizedCorrect);

    final partialCredit = !isCorrect &&
        _calculateSimilarity(normalizedStudent, normalizedCorrect) > 0.7;

    return {
      'questionType': 'fill_in_blank',
      'question': question['question'],
      'studentAnswer': studentAnswer,
      'correctAnswer': correctAnswer,
      'pointsEarned': isCorrect
          ? points
          : partialCredit
              ? (points * 0.5).round()
              : 0,
      'feedback': isCorrect
          ? 'Correct! ${question['explanation']}'
          : partialCredit
              ? 'Partially correct. Expected: "$correctAnswer". ${question['explanation']}'
              : 'Incorrect. Expected: "$correctAnswer". ${question['explanation']}',
      'correct': isCorrect,
      'subject': question['subject'],
      'topic': question['topic'],
    };
  }

  /// Grade short answer using Claude AI
  Future<Map<String, dynamic>> _gradeShortAnswer(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) async {
    try {
      final evaluation = await _claudeService.evaluateAnswer(
        question: question['question'] as String,
        correctAnswer: question['sampleAnswer'] as String,
        studentAnswer: studentAnswer,
        rubric: question['rubric'] as String?,
      );

      final quality = evaluation['quality'] as int;
      final pointsEarned = (points * quality / 5).round();

      return {
        'questionType': 'short_answer',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'sampleAnswer': question['sampleAnswer'],
        'pointsEarned': pointsEarned,
        'feedback': evaluation['feedback'],
        'quality': quality,
        'correct': quality >= 3,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    } catch (e) {
      Logger.error('Error grading short answer: $e');
      // Fallback: give partial credit
      return {
        'questionType': 'short_answer',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'pointsEarned': (points * 0.5).round(),
        'feedback':
            'Unable to grade automatically. Manual review may be needed.',
        'quality': 3,
        'correct': true,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    }
  }

  /// Calculate string similarity (simple Levenshtein-based)
  double _calculateSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final len1 = s1.length;
    final len2 = s2.length;
    final maxLen = len1 > len2 ? len1 : len2;

    // Simple approach: count matching characters
    int matches = 0;
    for (int i = 0; i < len1 && i < len2; i++) {
      if (s1[i] == s2[i]) matches++;
    }

    return matches / maxLen;
  }

  /// Identify failed sections for review
  List<Map<String, dynamic>> _identifyFailedSections(
    List<Map<String, dynamic>> gradingResults,
  ) {
    final failedSections = <Map<String, dynamic>>[];

    for (final result in gradingResults) {
      if (!(result['correct'] as bool? ?? false)) {
        failedSections.add({
          'subject': result['subject'],
          'topic': result['topic'],
          'question': result['question'],
          'feedback': result['feedback'],
        });
      }
    }

    return failedSections;
  }

  /// Handle cheating detection
  Future<Map<String, dynamic>> _handleCheating({
    required String userId,
    required String examId,
    required List<String> suspiciousActivities,
  }) async {
    Logger.warning('Cheating detected for user $userId on exam $examId');

    // Create failed submission
    final submissionId = 'submission_${DateTime.now().millisecondsSinceEpoch}';
    await _firestore.collection('exam_submissions').doc(submissionId).set({
      'submissionId': submissionId,
      'userId': userId,
      'examId': examId,
      'submittedAt': FieldValue.serverTimestamp(),
      'cheatingDetected': true,
      'suspiciousActivities': suspiciousActivities,
      'percentage': 0,
      'passed': false,
      'status': 'invalidated',
      'xpPenalty': -50, // XP reduction
      'examRescheduled': true,
    });

    // Reduce XP
    await _firestore.collection('users').doc(userId).update({
      'xp': FieldValue.increment(-50),
    });

    // Generate new exam
    // This would call ExamGenerationService to create a replacement exam

    return {
      'success': false,
      'cheatingDetected': true,
      'submissionId': submissionId,
      'message':
          '3 suspicious activities detected. Exam invalidated. XP reduced by 50. A new exam will be generated.',
      'xpPenalty': -50,
    };
  }

  /// Generate PDF report
  Future<void> _generatePDFReport({
    required String userId,
    required String submissionId,
    required Map<String, dynamic> examData,
    required Map<String, dynamic> submissionData,
  }) async {
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Text(
                  examData['title'] as String,
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),

                // Score Summary
                pw.Container(
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Score: ${submissionData['percentage']}%',
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Points: ${submissionData['earnedPoints']}/${submissionData['totalPoints']}',
                      ),
                      pw.Text(
                        'Status: ${submissionData['passed'] ? 'PASSED' : 'FAILED'}',
                        style: pw.TextStyle(
                          color: submissionData['passed'] as bool
                              ? PdfColors.green
                              : PdfColors.red,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(height: 20),

                // Question-by-question breakdown
                pw.Text(
                  'Detailed Results',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),

                // ... (detailed results would be added here)
              ],
            );
          },
        ),
      );

      // Save PDF to storage (placeholder - would upload to Firebase Storage)
      final pdfBytes = await pdf.save();

      // Store PDF URL in submission
      await _firestore.collection('exam_submissions').doc(submissionId).update({
        'pdfReportGenerated': true,
        'pdfSize': pdfBytes.length,
      });

      Logger.info('PDF report generated for submission $submissionId');
    } catch (e) {
      Logger.error('Error generating PDF report: $e');
    }
  }

  /// Release exam results at scheduled time (11:59 PM)
  /// This would be called by a Cloud Function
  Future<void> releaseExamResults({
    required String examId,
  }) async {
    try {
      // Find all submissions for this exam
      final submissions = await _firestore
          .collection('exam_submissions')
          .where('examId', isEqualTo: examId)
          .where('status', isEqualTo: 'graded')
          .get();

      for (final doc in submissions.docs) {
        await doc.reference.update({
          'status': 'released',
          'resultsReleasedAt': FieldValue.serverTimestamp(),
        });
      }

      Logger.info(
          'Released results for ${submissions.docs.length} submissions');
    } catch (e) {
      Logger.error('Error releasing exam results: $e');
    }
  }
}
