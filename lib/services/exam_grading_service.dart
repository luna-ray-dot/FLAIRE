import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../utils/logger.dart';
import 'ai/claude_service.dart';
import 'proctoring_service.dart';
import '../models/proctoring_setting.dart';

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
  final ProctoringService _proctoringService;

  ExamGradingService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
    ProctoringService? proctoringService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService,
        _proctoringService = proctoringService ?? ProctoringService();

  /// Submit exam and grade it
  Future<Map<String, dynamic>> submitAndGradeExam({
    required String userId,
    required String examId,
    required Map<int, String> answers,
    required List<String> suspiciousActivities,
  }) async {
    try {
      Logger.info('Grading exam $examId for user $userId');

      // Step 1: Get proctoring session and penalties
      final proctoringSession =
          await _proctoringService.getSessionByExamAndUser(examId, userId);
      final proctoringPenalty = proctoringSession?.totalPenaltyPoints ?? 0;
      final violations = proctoringSession?.events ?? [];

      Logger.info(
          'Proctoring penalty: -$proctoringPenalty points (${violations.length} violations)');

      // Step 2: Check for severe cheating (terminate exam)
      if (proctoringSession?.shouldTerminate() ?? false) {
        return await _handleSevereCheating(
          userId: userId,
          examId: examId,
          session: proctoringSession!,
        );
      }

      // Step 3: Check for suspicious activities
      final cheatingDetected = suspiciousActivities.length >= 3;

      if (cheatingDetected) {
        return await _handleCheating(
          userId: userId,
          examId: examId,
          suspiciousActivities: suspiciousActivities,
        );
      }

      // Step 4: Get exam questions
      final examDoc = await _firestore.collection('exams').doc(examId).get();
      if (!examDoc.exists) {
        throw Exception('Exam not found');
      }

      final examData = examDoc.data()!;
      final questions = examData['questions'] as List<dynamic>;

      // Step 5: Grade each question (with proctoring context)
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

      // Step 6: Apply proctoring penalty to final score
      final earnedBeforePenalty = earnedPoints;
      earnedPoints = (earnedPoints - proctoringPenalty).clamp(0, totalPoints);

      Logger.info('Score before penalty: $earnedBeforePenalty/$totalPoints');
      Logger.info(
          'Score after penalty (-$proctoringPenalty): $earnedPoints/$totalPoints');

      // Step 7: Calculate final score
      final percentage =
          totalPoints > 0 ? (earnedPoints / totalPoints * 100).round() : 0;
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

      case 'true_false':
        return _gradeTrueFalse(question, studentAnswer, points);

      case 'fill_in_blank':
      case 'fill_blank':
        return _gradeFillInBlank(question, studentAnswer, points);

      case 'short_answer':
        return await _gradeShortAnswer(question, studentAnswer, points);

      case 'essay':
        return await _gradeEssay(question, studentAnswer, points);

      case 'code':
        return await _gradeCode(question, studentAnswer, points);

      case 'math':
        return await _gradeMath(question, studentAnswer, points);

      case 'matching':
        return _gradeMatching(question, studentAnswer, points);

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

  /// Grade essay using enhanced Claude AI
  Future<Map<String, dynamic>> _gradeEssay(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) async {
    try {
      final evaluation = await _claudeService.evaluateAnswer(
        question: question['question'] as String,
        correctAnswer: question['sampleAnswer'] as String? ??
            question['correctAnswer'] as String? ??
            'See rubric',
        studentAnswer: studentAnswer,
        rubric: question['rubric'] as String?,
        keyPoints: question['keyPoints'] != null
            ? List<String>.from(question['keyPoints'] as List)
            : null,
        maxPoints: points,
        checkGrammar: true,
        checkStructure: true,
        questionType: 'essay',
      );

      final pointsEarned = evaluation['pointsEarned'] as double?;

      return {
        'questionType': 'essay',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'sampleAnswer': question['sampleAnswer'],
        'pointsEarned': pointsEarned?.round() ?? points ~/ 2,
        'feedback': evaluation['feedback'],
        'strengths': evaluation['strengths'],
        'improvements': evaluation['improvements'],
        'grammarIssues': evaluation['grammarIssues'],
        'structureIssues': evaluation['structureIssues'],
        'keyPointsCovered': evaluation['keyPointsCovered'],
        'keyPointsMissing': evaluation['keyPointsMissing'],
        'quality': evaluation['quality'],
        'correct': evaluation['isFullyCorrect'] as bool? ?? false,
        'partialCredit': evaluation['isPartiallyCorrect'] as bool? ?? false,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    } catch (e) {
      Logger.error('Error grading essay: $e');
      return {
        'questionType': 'essay',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'pointsEarned': (points * 0.6).round(),
        'feedback':
            'Essay received. Manual review may be needed for detailed feedback.',
        'quality': 3,
        'correct': true,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    }
  }

  /// Grade code question (basic validation)
  Future<Map<String, dynamic>> _gradeCode(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) async {
    try {
      final testCases = question['testCases'] as List?;
      final expectedOutput = question['expectedOutput'] as String?;
      final programmingLanguage = question['programmingLanguage'] as String?;

      // If test cases are provided, execute them
      if (testCases != null && testCases.isNotEmpty) {
        final testResults = await _executeTestCases(
          studentAnswer,
          testCases,
          programmingLanguage ?? 'python',
        );

        final passedTests = testResults['passedTests'] as int;
        final totalTests = testResults['totalTests'] as int;
        final testDetails =
            testResults['details'] as List<Map<String, dynamic>>;

        // Calculate points based on test pass rate
        final passRate = totalTests > 0 ? passedTests / totalTests : 0.0;
        final earnedPoints = (points * passRate).round();

        // Use AI for code quality evaluation if some tests pass
        if (passRate > 0) {
          final evaluation = await _claudeService.evaluateAnswer(
            question: question['question'] as String,
            correctAnswer: question['sampleAnswer'] as String? ??
                'See test cases for expected behavior',
            studentAnswer: studentAnswer,
            rubric: question['rubric'] as String?,
            maxPoints: points,
            questionType: 'code',
          );

          return {
            'questionType': 'code',
            'question': question['question'],
            'studentAnswer': studentAnswer,
            'programmingLanguage': programmingLanguage,
            'pointsEarned': earnedPoints,
            'feedback': _buildCodeFeedback(
              passedTests,
              totalTests,
              testDetails,
              evaluation['feedback'],
            ),
            'strengths': evaluation['strengths'],
            'improvements': evaluation['improvements'],
            'testResults': testDetails,
            'passedTests': passedTests,
            'totalTests': totalTests,
            'quality': evaluation['quality'],
            'correct': passRate == 1.0,
            'subject': question['subject'],
            'topic': question['topic'],
          };
        } else {
          // All tests failed, provide basic feedback
          return {
            'questionType': 'code',
            'question': question['question'],
            'studentAnswer': studentAnswer,
            'programmingLanguage': programmingLanguage,
            'pointsEarned': 0,
            'feedback': _buildCodeFeedback(
              passedTests,
              totalTests,
              testDetails,
              'All test cases failed. Review the expected behavior.',
            ),
            'testResults': testDetails,
            'passedTests': 0,
            'totalTests': totalTests,
            'quality': 0,
            'correct': false,
            'subject': question['subject'],
            'topic': question['topic'],
          };
        }
      }

      // No test cases: fall back to AI evaluation
      final evaluation = await _claudeService.evaluateAnswer(
        question: question['question'] as String,
        correctAnswer: question['sampleAnswer'] as String? ??
            expectedOutput ??
            'Code should meet the problem requirements',
        studentAnswer: studentAnswer,
        rubric: question['rubric'] as String?,
        maxPoints: points,
        questionType: 'code',
      );

      final pointsEarned = evaluation['pointsEarned'] as double?;

      return {
        'questionType': 'code',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'programmingLanguage': programmingLanguage,
        'pointsEarned': pointsEarned?.round() ?? points ~/ 2,
        'feedback': evaluation['feedback'],
        'strengths': evaluation['strengths'],
        'improvements': evaluation['improvements'],
        'quality': evaluation['quality'],
        'correct': evaluation['isFullyCorrect'] as bool? ?? false,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    } catch (e) {
      Logger.error('Error grading code: $e');
      return {
        'questionType': 'code',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'pointsEarned': (points * 0.5).round(),
        'feedback': 'Code received. Manual review may be needed. Error: $e',
        'quality': 3,
        'correct': true,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    }
  }

  /// Execute test cases against student code
  /// Returns: {passedTests: int, totalTests: int, details: List<Map>}
  Future<Map<String, dynamic>> _executeTestCases(
    String studentCode,
    List testCases,
    String programmingLanguage,
  ) async {
    final results = <Map<String, dynamic>>[];
    int passedTests = 0;

    for (var i = 0; i < testCases.length; i++) {
      final testCase = testCases[i] as Map<String, dynamic>;
      final input = testCase['input'] as String?;
      final expectedOutput = testCase['expectedOutput'] as String;
      final description =
          testCase['description'] as String? ?? 'Test case ${i + 1}';

      try {
        // Execute the student code with the test input
        final actualOutput = await _executeCode(
          studentCode,
          input ?? '',
          programmingLanguage,
        );

        // Compare output (trim whitespace for comparison)
        final passed = actualOutput.trim() == expectedOutput.trim();

        if (passed) {
          passedTests++;
        }

        results.add({
          'testNumber': i + 1,
          'description': description,
          'input': input ?? 'None',
          'expectedOutput': expectedOutput,
          'actualOutput': actualOutput,
          'passed': passed,
        });
      } catch (e) {
        results.add({
          'testNumber': i + 1,
          'description': description,
          'input': input ?? 'None',
          'expectedOutput': expectedOutput,
          'actualOutput': 'Error: $e',
          'passed': false,
        });
      }
    }

    return {
      'passedTests': passedTests,
      'totalTests': testCases.length,
      'details': results,
    };
  }

  /// Execute student code (placeholder for actual execution)
  /// TODO: Implement secure sandbox execution for each language
  Future<String> _executeCode(
    String code,
    String input,
    String programmingLanguage,
  ) async {
    // For security reasons, actual code execution should be done in a secure sandbox
    // This is a placeholder that returns a mock result
    //
    // In production, you would:
    // 1. Use a secure container (Docker) to run untrusted code
    // 2. Set resource limits (CPU, memory, time)
    // 3. Validate code for dangerous operations
    // 4. Use language-specific execution engines
    //
    // Example implementations:
    // - Python: Use RestrictedPython or subprocess with timeout
    // - Java: Compile and run in isolated JVM with SecurityManager
    // - JavaScript: Use vm2 or isolated-vm in Node.js backend
    // - C++: Compile with g++ and run with resource limits

    throw UnimplementedError(
      'Code execution is not yet implemented. '
      'For security, this requires a sandboxed execution environment. '
      'Currently falling back to AI evaluation.',
    );
  }

  /// Build comprehensive feedback from test results and AI evaluation
  String _buildCodeFeedback(
    int passedTests,
    int totalTests,
    List<Map<String, dynamic>> testDetails,
    String aiEvaluation,
  ) {
    final buffer = StringBuffer();

    // Test results summary
    buffer.writeln('📊 Test Results: $passedTests/$totalTests tests passed\n');

    // Individual test details
    for (final test in testDetails) {
      final passed = test['passed'] as bool;
      final icon = passed ? '✅' : '❌';
      final testNum = test['testNumber'];
      final description = test['description'];

      buffer.writeln('$icon Test $testNum: $description');

      if (!passed) {
        buffer.writeln('   Input: ${test['input']}');
        buffer.writeln('   Expected: ${test['expectedOutput']}');
        buffer.writeln('   Got: ${test['actualOutput']}');
      }
    }

    // AI evaluation
    if (aiEvaluation.isNotEmpty) {
      buffer.writeln('\n💡 Code Quality Analysis:');
      buffer.writeln(aiEvaluation);
    }

    return buffer.toString();
  }

  /// Grade math question
  Future<Map<String, dynamic>> _gradeMath(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) async {
    try {
      // Split answer and work if present
      final parts = studentAnswer.split('|||');
      final answer = parts[0].trim();
      final work = parts.length > 1 ? parts[1].trim() : null;

      final correctAnswer = question['correctAnswer'] as String;

      // Try exact string match first
      if (answer.toLowerCase().trim() == correctAnswer.toLowerCase().trim()) {
        return {
          'questionType': 'math',
          'question': question['question'],
          'studentAnswer': answer,
          'workShown': work,
          'correctAnswer': correctAnswer,
          'pointsEarned': points,
          'feedback': 'Correct! ${question['explanation'] ?? ""}',
          'correct': true,
          'subject': question['subject'],
          'topic': question['topic'],
        };
      }

      // Try numeric equivalence (handles decimals, fractions, percentages)
      final numericMatch = _checkNumericEquivalence(answer, correctAnswer);
      if (numericMatch) {
        return {
          'questionType': 'math',
          'question': question['question'],
          'studentAnswer': answer,
          'workShown': work,
          'correctAnswer': correctAnswer,
          'pointsEarned': points,
          'feedback':
              'Correct! (Alternative form accepted) ${question['explanation'] ?? ""}',
          'correct': true,
          'subject': question['subject'],
          'topic': question['topic'],
        };
      }

      // Use AI for partial credit evaluation
      final evaluation = await _claudeService.evaluateAnswer(
        question: question['question'] as String,
        correctAnswer: correctAnswer,
        studentAnswer:
            'Answer: $answer${work != null ? "\nWork shown: $work" : ""}',
        rubric: question['rubric'] as String?,
        maxPoints: points,
        questionType: 'math',
      );

      final pointsEarned = evaluation['pointsEarned'] as double?;

      return {
        'questionType': 'math',
        'question': question['question'],
        'studentAnswer': answer,
        'workShown': work,
        'correctAnswer': correctAnswer,
        'pointsEarned': pointsEarned?.round() ?? 0,
        'feedback': evaluation['feedback'],
        'quality': evaluation['quality'],
        'correct': evaluation['isFullyCorrect'] as bool? ?? false,
        'partialCredit': evaluation['isPartiallyCorredit'] as bool? ?? false,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    } catch (e) {
      Logger.error('Error grading math: $e');
      return {
        'questionType': 'math',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'pointsEarned': (points * 0.4).round(),
        'feedback': 'Answer received. Manual review may be needed.',
        'quality': 2,
        'correct': false,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    }
  }

  /// Helper method to check numeric equivalence between student answer and correct answer
  /// Handles decimals, fractions, percentages, and expressions like "x = 5"
  bool _checkNumericEquivalence(String studentAnswer, String correctAnswer) {
    try {
      // Extract numeric values from answers
      final studentValue = _extractNumericValue(studentAnswer);
      final correctValue = _extractNumericValue(correctAnswer);

      if (studentValue == null || correctValue == null) {
        return false;
      }

      // Use tolerance for floating point comparison (0.01%)
      final tolerance = correctValue.abs() * 0.0001;
      return (studentValue - correctValue).abs() <= tolerance;
    } catch (e) {
      return false;
    }
  }

  /// Extract numeric value from various formats
  double? _extractNumericValue(String answer) {
    try {
      final cleaned = answer.trim().toLowerCase();

      // Handle variable equations like "x = 5" or "y = 3.14"
      if (cleaned.contains('=')) {
        final parts = cleaned.split('=');
        if (parts.length == 2) {
          return _extractNumericValue(parts[1].trim());
        }
      }

      // Handle percentages: "50%" → 0.5
      if (cleaned.endsWith('%')) {
        final numStr = cleaned.substring(0, cleaned.length - 1).trim();
        final num = double.tryParse(numStr);
        return num != null ? num / 100.0 : null;
      }

      // Handle fractions: "1/2" → 0.5
      if (cleaned.contains('/') && !cleaned.contains(' ')) {
        final parts = cleaned.split('/');
        if (parts.length == 2) {
          final numerator = double.tryParse(parts[0].trim());
          final denominator = double.tryParse(parts[1].trim());
          if (numerator != null && denominator != null && denominator != 0) {
            return numerator / denominator;
          }
        }
      }

      // Handle decimals and integers: "3.14", "42"
      return double.tryParse(cleaned);
    } catch (e) {
      return null;
    }
  }

  /// Grade matching question
  Map<String, dynamic> _gradeMatching(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) {
    try {
      // Parse student answer: "term1:def1|term2:def2|term3:def3"
      final studentPairs = <String, String>{};
      final pairs = studentAnswer.split('|');

      for (final pair in pairs) {
        final parts = pair.split(':');
        if (parts.length == 2) {
          studentPairs[parts[0].trim()] = parts[1].trim();
        }
      }

      // Get correct pairs
      final correctPairs =
          Map<String, String>.from(question['matchingPairs'] as Map? ?? {});

      // Calculate matches
      int correctMatches = 0;
      final totalPairs = correctPairs.length;

      for (final entry in studentPairs.entries) {
        if (correctPairs[entry.key] == entry.value) {
          correctMatches++;
        }
      }

      final percentage = correctMatches / totalPairs;
      final pointsEarned = (points * percentage).round();
      final isCorrect = correctMatches == totalPairs;

      return {
        'questionType': 'matching',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'correctMatches': correctMatches,
        'totalPairs': totalPairs,
        'pointsEarned': pointsEarned,
        'feedback': isCorrect
            ? 'Perfect! All matches correct.'
            : 'You got $correctMatches out of $totalPairs matches correct.',
        'correct': isCorrect,
        'partialCredit': percentage >= 0.5 && percentage < 1.0,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    } catch (e) {
      Logger.error('Error grading matching: $e');
      return {
        'questionType': 'matching',
        'question': question['question'],
        'studentAnswer': studentAnswer,
        'pointsEarned': 0,
        'feedback': 'Error grading matching question.',
        'correct': false,
        'subject': question['subject'],
        'topic': question['topic'],
      };
    }
  }

  /// Grade true/false question
  Map<String, dynamic> _gradeTrueFalse(
    Map<String, dynamic> question,
    String studentAnswer,
    int points,
  ) {
    final correctAnswer = (question['correctAnswer'] as String).toLowerCase();
    final normalizedAnswer = studentAnswer.toLowerCase().trim();

    final isCorrect = normalizedAnswer == correctAnswer ||
        (correctAnswer == 'true' && normalizedAnswer == 't') ||
        (correctAnswer == 'false' && normalizedAnswer == 'f');

    return {
      'questionType': 'true_false',
      'question': question['question'],
      'studentAnswer': studentAnswer,
      'correctAnswer': correctAnswer,
      'pointsEarned': isCorrect ? points : 0,
      'feedback': isCorrect
          ? 'Correct! ${question['explanation'] ?? ""}'
          : 'Incorrect. ${question['explanation'] ?? ""}',
      'correct': isCorrect,
      'subject': question['subject'],
      'topic': question['topic'],
    };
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
  /// Handle severe cheating (immediate termination due to proctoring violations)
  Future<Map<String, dynamic>> _handleSevereCheating({
    required String userId,
    required String examId,
    required ProctoringSession session,
  }) async {
    Logger.warning(
        'SEVERE cheating detected for user $userId on exam $examId - Total Penalty: ${session.totalPenaltyPoints} points');

    // Create failed submission with proctoring details
    final submissionId = 'submission_${DateTime.now().millisecondsSinceEpoch}';
    await _firestore.collection('exam_submissions').doc(submissionId).set({
      'submissionId': submissionId,
      'userId': userId,
      'examId': examId,
      'submittedAt': FieldValue.serverTimestamp(),
      'cheatingDetected': true,
      'proctoringViolations': session.totalViolations,
      'proctoringPenalty': session.totalPenaltyPoints,
      'violationSummary': session.getViolationSummary(),
      'percentage': 0,
      'passed': false,
      'status': 'terminated',
      'xpPenalty': -100, // Severe XP reduction
      'examRescheduled': true,
      'terminationReason':
          session.terminationReason ?? 'Severe proctoring violations',
    });

    // Severe XP reduction
    await _firestore.collection('users').doc(userId).update({
      'xp': FieldValue.increment(-100),
    });

    return {
      'success': false,
      'cheatingDetected': true,
      'severeCheating': true,
      'submissionId': submissionId,
      'message':
          'Exam terminated due to severe proctoring violations. Total penalty: ${session.totalPenaltyPoints} points. XP reduced by 100.',
      'xpPenalty': -100,
      'proctoringPenalty': session.totalPenaltyPoints,
      'violations': session.totalViolations,
      'violationSummary': session.getViolationSummary(),
    };
  }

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
