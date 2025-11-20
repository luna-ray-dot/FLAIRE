import 'dart:math';
import 'dart:convert';
import '../models/enhanced_battle.dart';
import '../utils/logger.dart';
import 'ai/claude_service.dart';

/// Enhanced Grading Service with automated grading, rubrics, and partial credit
///
/// Features:
/// - Automated answer comparison (multiple choice, text, numeric)
/// - AI-powered essay grading with Claude
/// - Rubric-based grading system
/// - Partial credit calculation
/// - Fuzzy matching for text answers
/// - Answer pattern recognition
/// - Real-time grading feedback
class GradingService {
  factory GradingService() => _instance;
  GradingService._internal();
  static final GradingService _instance = GradingService._internal();

  // AI Service for essay grading
  final ClaudeService _claudeService = ClaudeService();

  // Grade Scale Constants
  static const Map<String, double> gradeScale = {
    'A+': 97.0,
    'A': 93.0,
    'A-': 90.0,
    'B+': 87.0,
    'B': 83.0,
    'B-': 80.0,
    'C+': 77.0,
    'C': 73.0,
    'C-': 70.0,
    'D+': 67.0,
    'D': 63.0,
    'D-': 60.0,
    'F': 0.0,
  };

  static const Map<String, Color> gradeColors = {
    'A+': Color(0xFF4CAF50), // Green
    'A': Color(0xFF4CAF50), // Green
    'A-': Color(0xFF4CAF50), // Green
    'B+': Color(0xFF2196F3), // Blue
    'B': Color(0xFF2196F3), // Blue
    'B-': Color(0xFF2196F3), // Blue
    'C+': Color(0xFFFF9800), // Orange
    'C': Color(0xFFFF9800), // Orange
    'C-': Color(0xFFFF9800), // Orange
    'D+': Color(0xFFF44336), // Red
    'D': Color(0xFFF44336), // Red
    'D-': Color(0xFFF44336), // Red
    'F': Color(0xFF9E9E9E), // Grey
  };

  /// **NEW**: Automated grading with answer comparison
  /// Includes proctoring penalty deduction system
  Future<GradingResult> gradeAnswers({
    required List<QuestionAnswer> answers,
    required int timeSpent,
    required int totalTime,
    required BattleDifficulty difficulty,
    Rubric? rubric,
    Map<String, dynamic>? proctoringData,
  }) async {
    Logger.info('🎓 Grading ${answers.length} answers...');

    int correctAnswers = 0;
    double totalPoints = 0.0;
    double earnedPoints = 0.0;
    final List<AnswerFeedback> feedback = [];

    for (final answer in answers) {
      final result = await gradeAnswer(
        answer: answer,
        rubric: rubric,
      );

      if (result.isFullyCorrect) correctAnswers++;
      earnedPoints += result.pointsEarned;
      totalPoints += result.pointsPossible;
      feedback.add(result);
    }

    // Calculate proctoring penalty if data provided
    double proctoringPenalty = 0.0;
    Map<String, dynamic> proctoringPenaltyDetails = {};

    if (proctoringData != null) {
      final penaltyResult =
          _calculateProctoringPenalty(proctoringData, totalPoints);
      proctoringPenalty = penaltyResult['penaltyPoints'];
      proctoringPenaltyDetails = penaltyResult;

      Logger.warning(
          '⚠️ Proctoring penalty applied: ${proctoringPenalty.toStringAsFixed(1)} points');
    }

    // Deduct proctoring penalty from earned points
    final finalEarnedPoints =
        (earnedPoints - proctoringPenalty).clamp(0.0, totalPoints);

    final percentage =
        totalPoints > 0 ? (finalEarnedPoints / totalPoints) * 100 : 0.0;
    final letterGrade = _calculateLetterGrade(percentage);
    final gradePoints = _calculateGradePoints(letterGrade);

    final answerTimes = answers.map((a) => a.timeSpent.toString()).toList();
    final performanceMetrics = _calculatePerformanceMetrics(
      correctAnswers,
      answers.length,
      timeSpent,
      totalTime,
      answerTimes,
      difficulty,
    );

    final modifiers = _calculateGradeModifiers(
      percentage,
      timeSpent,
      totalTime,
      answerTimes,
    );

    Logger.info(
        '✅ Grading complete: ${percentage.toStringAsFixed(1)}% ($letterGrade)');
    Logger.info('   Correct: $correctAnswers/${answers.length}');
    Logger.info(
        '   Base Points: ${earnedPoints.toStringAsFixed(1)}/$totalPoints');
    if (proctoringPenalty > 0) {
      Logger.info(
          '   Proctoring Penalty: -${proctoringPenalty.toStringAsFixed(1)} points');
      Logger.info(
          '   Final Points: ${finalEarnedPoints.toStringAsFixed(1)}/$totalPoints');
    }

    return GradingResult(
      percentage: percentage,
      letterGrade: letterGrade,
      gradePoints: gradePoints,
      performanceMetrics: performanceMetrics,
      modifiers: modifiers,
      feedback: feedback,
      totalPoints: totalPoints,
      earnedPoints: finalEarnedPoints,
      color: gradeColors[letterGrade] ?? const Color(0xFF9E9E9E),
      proctoringPenalty: proctoringPenalty,
      proctoringPenaltyDetails: proctoringPenaltyDetails,
    );
  }

  /// **NEW**: Grade a single answer with partial credit
  Future<AnswerFeedback> gradeAnswer({
    required QuestionAnswer answer,
    Rubric? rubric,
  }) async {
    final questionType = answer.questionType;
    final userAnswer = answer.userAnswer;
    final correctAnswer = answer.correctAnswer;

    double pointsEarned = 0.0;
    double pointsPossible = rubric?.totalPoints ?? 1.0;
    bool isFullyCorrect = false;
    bool isPartiallyCorrect = false;
    String feedback = '';
    List<String> strengths = [];
    List<String> improvements = [];

    switch (questionType) {
      case QuestionType.multipleChoice:
        final result = _gradeMultipleChoice(userAnswer, correctAnswer);
        isFullyCorrect = result;
        pointsEarned = result ? pointsPossible : 0.0;
        feedback = result
            ? 'Correct!'
            : 'Incorrect. The correct answer is: $correctAnswer';
        if (result) strengths.add('Accurate answer selection');
        if (!result) improvements.add('Review the concept and try again');
        break;

      case QuestionType.trueFalse:
        final result = _gradeTrueFalse(userAnswer, correctAnswer);
        isFullyCorrect = result;
        pointsEarned = result ? pointsPossible : 0.0;
        feedback = result
            ? 'Correct!'
            : 'Incorrect. The correct answer is: $correctAnswer';
        if (result) strengths.add('Correct true/false identification');
        break;

      case QuestionType.text:
      case QuestionType.shortAnswer:
        final result = _gradeTextAnswer(
          userAnswer: userAnswer,
          correctAnswer: correctAnswer,
          rubric: rubric,
        );
        isFullyCorrect = result.score >= 0.95;
        isPartiallyCorrect = result.score >= 0.5 && result.score < 0.95;
        pointsEarned = pointsPossible * result.score;
        feedback = result.feedback;
        strengths.addAll(result.strengths);
        improvements.addAll(result.improvements);
        break;

      case QuestionType.numeric:
        final result = _gradeNumericAnswer(
          userAnswer: userAnswer,
          correctAnswer: correctAnswer,
          tolerance: rubric?.numericTolerance ?? 0.01,
        );
        isFullyCorrect = result.isExact;
        isPartiallyCorrect = result.isWithinTolerance && !result.isExact;
        pointsEarned = result.isExact
            ? pointsPossible
            : (result.isWithinTolerance ? pointsPossible * 0.8 : 0.0);
        feedback = result.feedback;
        if (result.isExact) strengths.add('Exact numerical answer');
        if (result.isWithinTolerance && !result.isExact) {
          strengths.add('Answer within acceptable tolerance');
        }
        break;

      case QuestionType.matching:
        final result = _gradeMatchingAnswer(userAnswer, correctAnswer);
        isFullyCorrect = result.score >= 1.0;
        isPartiallyCorrect = result.score > 0 && result.score < 1.0;
        pointsEarned = pointsPossible * result.score;
        feedback = result.feedback;
        strengths.add('${result.correctMatches} correct matches');
        if (result.incorrectMatches > 0) {
          improvements
              .add('Review ${result.incorrectMatches} incorrect matches');
        }
        break;

      case QuestionType.essay:
        // AI-enhanced essay grading with Claude
        try {
          final essayResult = await _gradeEssayWithAI(
            question:
                answer.questionId, // In real impl, pass full question text
            userAnswer: userAnswer,
            rubric: rubric,
            maxPoints: pointsPossible,
          );

          pointsEarned = essayResult.pointsEarned;
          isFullyCorrect = essayResult.pointsEarned >= pointsPossible * 0.9;
          isPartiallyCorrect = essayResult.pointsEarned >= pointsPossible * 0.5;
          feedback = essayResult.feedback;
          strengths.addAll(essayResult.strengths);
          improvements.addAll(essayResult.improvements);

          Logger.info(
              '✍️ Essay graded with AI: ${pointsEarned.toStringAsFixed(1)}/$pointsPossible points');
        } catch (e) {
          // Fallback to basic grading if AI fails
          Logger.warning('⚠️ AI essay grading failed, using fallback: $e');

          // Simple word count and structure analysis as fallback
          final words = userAnswer.trim().split(RegExp(r'\s+'));
          final wordCount = words.length;
          final hasParagraphs = userAnswer.contains('\n\n');
          final hasCapitalization = userAnswer.isNotEmpty &&
              userAnswer[0] == userAnswer[0].toUpperCase();

          // Award points based on effort and structure
          double effortScore = 0.0;
          if (wordCount >= 50) effortScore += 0.2;
          if (wordCount >= 100) effortScore += 0.1;
          if (wordCount >= 200) effortScore += 0.1;
          if (hasParagraphs) effortScore += 0.1;
          if (hasCapitalization) effortScore += 0.05;

          pointsEarned = pointsPossible * (0.4 + effortScore).clamp(0.0, 0.7);
          feedback =
              'Essay submitted ($wordCount words). Automatic grading unavailable - manual review recommended.';
          improvements.add('AI grading service temporarily unavailable');
        }
        break;
    }

    return AnswerFeedback(
      questionId: answer.questionId,
      questionType: questionType,
      userAnswer: userAnswer,
      correctAnswer: correctAnswer,
      pointsEarned: pointsEarned,
      pointsPossible: pointsPossible,
      isFullyCorrect: isFullyCorrect,
      isPartiallyCorrect: isPartiallyCorrect,
      feedback: feedback,
      strengths: strengths,
      improvements: improvements,
    );
  }

  /// AI-powered essay grading using Claude
  Future<EssayGradingResult> _gradeEssayWithAI({
    required String question,
    required String userAnswer,
    Rubric? rubric,
    required double maxPoints,
  }) async {
    final rubricText = rubric != null
        ? rubric.criteria
            .map((c) => '- ${c.name}: ${c.description} (${c.points} points)')
            .join('\n')
        : '''Grade based on:
- Content accuracy and completeness (40%)
- Organization and structure (20%)
- Clarity and coherence (20%)
- Grammar and writing quality (20%)''';
    final prompt =
        '''You are an expert educational grader. Grade the following essay answer.

**QUESTION:**
$question

**STUDENT ANSWER:**
$userAnswer

**GRADING RUBRIC:**
$rubricText

**MAXIMUM POINTS:** $maxPoints

**INSTRUCTIONS:**
1. Analyze the essay for content accuracy, organization, clarity, and writing quality
2. Assign points based on the rubric (0-$maxPoints)
3. Identify specific strengths in the answer
4. Provide actionable improvements
5. Give detailed, constructive feedback

**OUTPUT FORMAT (JSON only, no markdown):**
{
  "pointsEarned": <number between 0 and $maxPoints>,
  "strengths": ["strength1", "strength2", "strength3"],
  "improvements": ["improvement1", "improvement2", "improvement3"],
  "feedback": "<2-3 sentence detailed feedback>",
  "assessment": "<excellent|good|fair|poor>"
}

Provide your grading now:''';

    try {
      final response = await _claudeService.chat(
        prompt,
        systemPrompt:
            'You are an expert educational AI assistant specializing in essay grading and feedback.',
        temperature: 0.3, // Lower temperature for consistent grading
        maxTokens: 1024,
      );

      // Parse JSON response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch == null) {
        throw Exception('Failed to parse grading response from AI');
      }

      final data = json.decode(jsonMatch.group(0)!);

      return EssayGradingResult(
        pointsEarned: (data['pointsEarned'] as num).toDouble(),
        maxPoints: maxPoints,
        feedback: data['feedback'] as String,
        strengths: List<String>.from(data['strengths'] as List),
        improvements: List<String>.from(data['improvements'] as List),
        assessment: data['assessment'] as String,
      );
    } catch (e, stackTrace) {
      Logger.error('Error in AI essay grading: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Multiple choice grading (exact match)
  bool _gradeMultipleChoice(String userAnswer, String correctAnswer) {
    return userAnswer.trim().toLowerCase() ==
        correctAnswer.trim().toLowerCase();
  }

  /// True/False grading
  bool _gradeTrueFalse(String userAnswer, String correctAnswer) {
    final user = userAnswer.trim().toLowerCase();
    final correct = correctAnswer.trim().toLowerCase();

    // Normalize variations
    final userNormalized =
        (user == 'true' || user == 't' || user == '1' || user == 'yes')
            ? 'true'
            : 'false';
    final correctNormalized = (correct == 'true' ||
            correct == 't' ||
            correct == '1' ||
            correct == 'yes')
        ? 'true'
        : 'false';

    return userNormalized == correctNormalized;
  }

  /// Text answer grading with fuzzy matching and partial credit
  TextGradingResult _gradeTextAnswer({
    required String userAnswer,
    required String correctAnswer,
    Rubric? rubric,
  }) {
    final user = userAnswer.trim().toLowerCase();
    final correct = correctAnswer.trim().toLowerCase();

    // Exact match
    if (user == correct) {
      return TextGradingResult(
        score: 1.0,
        feedback: 'Perfect match!',
        strengths: ['Exact answer'],
        improvements: [],
      );
    }

    // Calculate similarity score
    final similarityScore = _calculateStringSimilarity(user, correct);

    // Check for key terms
    final keyTermsScore = _calculateKeyTermsScore(user, correct, rubric);

    // Combine scores (weighted average)
    final finalScore = (similarityScore * 0.6) + (keyTermsScore * 0.4);

    List<String> strengths = [];
    List<String> improvements = [];
    String feedback = '';

    if (finalScore >= 0.95) {
      feedback = 'Excellent! Very close to the expected answer.';
      strengths.add('Strong understanding demonstrated');
    } else if (finalScore >= 0.8) {
      feedback = 'Good answer with minor differences.';
      strengths.add('Core concepts identified');
      improvements.add('Include more specific details');
    } else if (finalScore >= 0.6) {
      feedback = 'Partial credit: Some key concepts present.';
      strengths.add('Some correct elements');
      improvements.add('Review key concepts: $correctAnswer');
    } else if (finalScore >= 0.3) {
      feedback = 'Minimal credit: Answer lacks key concepts.';
      improvements.add('Study the material more thoroughly');
      improvements.add('Expected answer: $correctAnswer');
    } else {
      feedback = 'Incorrect. Please review the material.';
      improvements.add('Expected answer: $correctAnswer');
    }

    return TextGradingResult(
      score: finalScore,
      feedback: feedback,
      strengths: strengths,
      improvements: improvements,
    );
  }

  /// Calculate string similarity using Levenshtein distance
  double _calculateStringSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final distance = _levenshteinDistance(s1, s2);
    final maxLength = max(s1.length, s2.length);
    return 1.0 - (distance / maxLength);
  }

  /// Levenshtein distance algorithm
  int _levenshteinDistance(String s1, String s2) {
    final m = s1.length;
    final n = s2.length;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));

    for (int i = 0; i <= m; i++) {
      dp[i][0] = i;
    }
    for (int j = 0; j <= n; j++) {
      dp[0][j] = j;
    }

    for (int i = 1; i <= m; i++) {
      for (int j = 1; j <= n; j++) {
        if (s1[i - 1] == s2[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1];
        } else {
          dp[i][j] =
              1 + [dp[i - 1][j], dp[i][j - 1], dp[i - 1][j - 1]].reduce(min);
        }
      }
    }

    return dp[m][n];
  }

  /// Calculate score based on key terms presence
  double _calculateKeyTermsScore(
      String userAnswer, String correctAnswer, Rubric? rubric) {
    final keyTerms = rubric?.keyTerms ?? _extractKeyTerms(correctAnswer);
    if (keyTerms.isEmpty) return 1.0;

    int foundTerms = 0;
    for (final term in keyTerms) {
      if (userAnswer.contains(term.toLowerCase())) {
        foundTerms++;
      }
    }

    return foundTerms / keyTerms.length;
  }

  /// Extract key terms from correct answer
  List<String> _extractKeyTerms(String text) {
    // Remove common words and extract significant terms
    final words = text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 3)
        .where((word) => !_commonWords.contains(word))
        .toList();

    return words.take(5).toList(); // Top 5 significant words
  }

  static const Set<String> _commonWords = {
    'the',
    'and',
    'for',
    'that',
    'this',
    'with',
    'from',
    'they',
    'have',
    'which',
    'their',
    'would',
    'there',
    'about',
  };

  /// Numeric answer grading with tolerance
  NumericGradingResult _gradeNumericAnswer({
    required String userAnswer,
    required String correctAnswer,
    double tolerance = 0.01,
  }) {
    final userNum = double.tryParse(userAnswer.trim());
    final correctNum = double.tryParse(correctAnswer.trim());

    if (userNum == null || correctNum == null) {
      return NumericGradingResult(
        isExact: false,
        isWithinTolerance: false,
        feedback: 'Invalid numeric format',
      );
    }

    final difference = (userNum - correctNum).abs();
    final percentDiff =
        correctNum != 0 ? (difference / correctNum.abs()) : difference;

    final isExact = difference < 0.0001; // Essentially zero
    final isWithinTolerance = percentDiff <= tolerance;

    String feedback = '';
    if (isExact) {
      feedback = 'Exact answer!';
    } else if (isWithinTolerance) {
      feedback =
          'Answer within acceptable range (±${(tolerance * 100).toStringAsFixed(1)}%)';
    } else {
      feedback = 'Incorrect. Expected: $correctNum, Got: $userNum';
    }

    return NumericGradingResult(
      isExact: isExact,
      isWithinTolerance: isWithinTolerance,
      feedback: feedback,
    );
  }

  /// Matching question grading
  MatchingGradingResult _gradeMatchingAnswer(
      String userAnswer, String correctAnswer) {
    // Format: "A:1,B:2,C:3" (user answer and correct answer)
    final userPairs = _parseMatchingPairs(userAnswer);
    final correctPairs = _parseMatchingPairs(correctAnswer);

    int correctMatches = 0;
    int totalPairs = correctPairs.length;

    for (final entry in correctPairs.entries) {
      if (userPairs[entry.key] == entry.value) {
        correctMatches++;
      }
    }

    final score = totalPairs > 0 ? correctMatches / totalPairs : 0.0;
    final incorrectMatches = totalPairs - correctMatches;

    return MatchingGradingResult(
      score: score,
      correctMatches: correctMatches,
      incorrectMatches: incorrectMatches,
      feedback: '$correctMatches out of $totalPairs matches correct',
    );
  }

  /// Parse matching pairs from string format
  Map<String, String> _parseMatchingPairs(String pairsString) {
    final pairs = <String, String>{};
    final items = pairsString.split(',');

    for (final item in items) {
      final parts = item.split(':');
      if (parts.length == 2) {
        pairs[parts[0].trim()] = parts[1].trim();
      }
    }

    return pairs;
  }

  GradeResult calculateGrade({
    required int correctAnswers,
    required int totalQuestions,
    required int timeSpent,
    required int totalTime,
    required BattleDifficulty difficulty,
    required List<String> answerTimes,
  }) {
    // Calculate percentage
    final percentage =
        totalQuestions > 0 ? (correctAnswers / totalQuestions) * 100 : 0.0;

    // Calculate letter grade
    final letterGrade = _calculateLetterGrade(percentage);

    // Calculate grade points (GPA scale)
    final gradePoints = _calculateGradePoints(letterGrade);

    // Calculate performance metrics
    final performanceMetrics = _calculatePerformanceMetrics(
      correctAnswers,
      totalQuestions,
      timeSpent,
      totalTime,
      answerTimes,
      difficulty,
    );

    // Calculate grade modifiers
    final modifiers = _calculateGradeModifiers(
      percentage,
      timeSpent,
      totalTime,
      answerTimes,
    );

    return GradeResult(
      percentage: percentage,
      letterGrade: letterGrade,
      gradePoints: gradePoints,
      performanceMetrics: performanceMetrics,
      modifiers: modifiers,
      color: gradeColors[letterGrade] ?? const Color(0xFF9E9E9E),
    );
  }

  String _calculateLetterGrade(double percentage) {
    if (percentage >= 97.0) return 'A+';
    if (percentage >= 93.0) return 'A';
    if (percentage >= 90.0) return 'A-';
    if (percentage >= 87.0) return 'B+';
    if (percentage >= 83.0) return 'B';
    if (percentage >= 80.0) return 'B-';
    if (percentage >= 77.0) return 'C+';
    if (percentage >= 73.0) return 'C';
    if (percentage >= 70.0) return 'C-';
    if (percentage >= 67.0) return 'D+';
    if (percentage >= 63.0) return 'D';
    if (percentage >= 60.0) return 'D-';
    return 'F';
  }

  double _calculateGradePoints(String letterGrade) {
    switch (letterGrade) {
      case 'A+':
        return 4.0;
      case 'A':
        return 4.0;
      case 'A-':
        return 3.7;
      case 'B+':
        return 3.3;
      case 'B':
        return 3.0;
      case 'B-':
        return 2.7;
      case 'C+':
        return 2.3;
      case 'C':
        return 2.0;
      case 'C-':
        return 1.7;
      case 'D+':
        return 1.3;
      case 'D':
        return 1.0;
      case 'D-':
        return 0.7;
      default:
        return 0.0;
    }
  }

  PerformanceMetrics _calculatePerformanceMetrics(
    int correctAnswers,
    int totalQuestions,
    int timeSpent,
    int totalTime,
    List<String> answerTimes,
    BattleDifficulty difficulty,
  ) {
    final accuracy =
        totalQuestions > 0 ? (correctAnswers / totalQuestions) * 100 : 0.0;
    final timeEfficiency =
        totalTime > 0 ? ((totalTime - timeSpent) / totalTime) * 100 : 0.0;
    final averageAnswerTime = _calculateAverageAnswerTime(answerTimes);
    final consistency = _calculateConsistency(answerTimes);

    return PerformanceMetrics(
      accuracy: accuracy,
      timeEfficiency: timeEfficiency,
      averageAnswerTime: averageAnswerTime,
      consistency: consistency,
      difficulty: difficulty,
    );
  }

  double _calculateAverageAnswerTime(List<String> answerTimes) {
    if (answerTimes.isEmpty) return 0.0;

    final times = answerTimes.map((time) => int.tryParse(time) ?? 0).toList();
    final sum = times.reduce((a, b) => a + b);
    return sum / times.length;
  }

  double _calculateConsistency(List<String> answerTimes) {
    if (answerTimes.length < 2) return 100.0;

    final times = answerTimes.map((time) => int.tryParse(time) ?? 0).toList();
    final mean = times.reduce((a, b) => a + b) / times.length;
    final variance =
        times.map((time) => pow(time - mean, 2)).reduce((a, b) => a + b) /
            times.length;
    final standardDeviation = sqrt(variance);

    // Convert to consistency percentage (lower deviation = higher consistency)
    final maxDeviation = mean * 0.5; // 50% of mean as max deviation
    final consistency =
        max(0.0, 100.0 - (standardDeviation / maxDeviation) * 100);

    return consistency;
  }

  /// Calculate proctoring penalty based on suspicious activities
  /// Returns penalty points and detailed breakdown
  Map<String, dynamic> _calculateProctoringPenalty(
    Map<String, dynamic> proctoringData,
    double totalPoints,
  ) {
    final activities = proctoringData['suspiciousActivities'] as List? ?? [];

    // Penalty structure (percentage of total points):
    // - low severity: 0.5% per occurrence
    // - medium severity: 1.0% per occurrence
    // - high severity: 2.0% per occurrence
    // - critical severity: 5.0% per occurrence
    // - app_leave severity: 10.0% per occurrence (MOST SEVERE - leaving app during exam)

    final penaltyRates = {
      'low': 0.005, // 0.5%
      'medium': 0.01, // 1.0%
      'high': 0.02, // 2.0%
      'critical': 0.05, // 5.0%
      'app_leave': 0.10, // 10.0% - CRITICAL: User left the app
    };

    double totalPenaltyPercentage = 0.0;
    final Map<String, int> severityCounts = {
      'low': 0,
      'medium': 0,
      'high': 0,
      'critical': 0,
      'app_leave': 0,
    };

    // Count activities by severity
    for (final activity in activities) {
      final severity = activity['severity'] as String? ?? 'medium';
      severityCounts[severity] = (severityCounts[severity] ?? 0) + 1;
    }

    // Calculate penalty for each severity level
    final Map<String, double> penaltyBySeverity = {};
    for (final entry in severityCounts.entries) {
      if (entry.value > 0) {
        final penalty = (penaltyRates[entry.key] ?? 0.01) * entry.value;
        penaltyBySeverity[entry.key] = penalty;
        totalPenaltyPercentage += penalty;
      }
    }

    // Cap penalty at 30% maximum
    totalPenaltyPercentage = totalPenaltyPercentage.clamp(0.0, 0.30);

    final penaltyPoints =
        (totalPoints * totalPenaltyPercentage).roundToDouble();

    Logger.warning('🚨 Proctoring Penalty Calculation:');
    Logger.warning('   Total Activities: ${activities.length}');
    for (final entry in severityCounts.entries) {
      if (entry.value > 0) {
        Logger.warning(
            '   ${entry.key}: ${entry.value} (${(penaltyBySeverity[entry.key]! * 100).toStringAsFixed(1)}% penalty)');
      }
    }
    Logger.warning(
        '   Total Penalty: ${(totalPenaltyPercentage * 100).toStringAsFixed(1)}% = $penaltyPoints points');

    return {
      'penaltyPoints': penaltyPoints,
      'penaltyPercentage': totalPenaltyPercentage * 100,
      'severityCounts': severityCounts,
      'penaltyBySeverity': penaltyBySeverity
          .map((k, v) => MapEntry(k, v * 100)), // Convert to percentage
      'totalActivities': activities.length,
      'maxPenaltyApplied': totalPenaltyPercentage >= 0.30,
    };
  }

  List<GradeModifier> _calculateGradeModifiers(
    double percentage,
    int timeSpent,
    int totalTime,
    List<String> answerTimes,
  ) {
    final modifiers = <GradeModifier>[];

    // Speed modifier
    if (timeSpent < totalTime * 0.5) {
      modifiers.add(const GradeModifier(
        type: 'speed',
        description: 'Quick completion',
        impact: 0.1,
        positive: true,
      ));
    } else if (timeSpent > totalTime * 0.9) {
      modifiers.add(const GradeModifier(
        type: 'speed',
        description: 'Slow completion',
        impact: -0.05,
        positive: false,
      ));
    }

    // Consistency modifier
    final consistency = _calculateConsistency(answerTimes);
    if (consistency > 80) {
      modifiers.add(const GradeModifier(
        type: 'consistency',
        description: 'Consistent performance',
        impact: 0.05,
        positive: true,
      ));
    } else if (consistency < 40) {
      modifiers.add(const GradeModifier(
        type: 'consistency',
        description: 'Inconsistent performance',
        impact: -0.05,
        positive: false,
      ));
    }

    // Perfect score modifier
    if (percentage == 100.0) {
      modifiers.add(const GradeModifier(
        type: 'perfect',
        description: 'Perfect score',
        impact: 0.1,
        positive: true,
      ));
    }

    return modifiers;
  }

  GradeDistribution calculateGradeDistribution(List<GradeResult> grades) {
    final distribution = <String, int>{};
    double totalGradePoints = 0.0;
    double totalPercentage = 0.0;

    for (final grade in grades) {
      distribution[grade.letterGrade] =
          (distribution[grade.letterGrade] ?? 0) + 1;
      totalGradePoints += grade.gradePoints;
      totalPercentage += grade.percentage;
    }

    final averageGradePoints =
        grades.isNotEmpty ? totalGradePoints / grades.length : 0.0;
    final averagePercentage =
        grades.isNotEmpty ? totalPercentage / grades.length : 0.0;
    final averageLetterGrade = _calculateLetterGrade(averagePercentage);

    return GradeDistribution(
      distribution: distribution,
      averageGradePoints: averageGradePoints,
      averagePercentage: averagePercentage,
      averageLetterGrade: averageLetterGrade,
      totalParticipants: grades.length,
    );
  }

  GradeComparison compareGrades(
      GradeResult userGrade, GradeDistribution distribution) {
    final userPercentile =
        _calculatePercentile(userGrade.percentage, distribution);
    final userRank = _calculateRank(userGrade.percentage, distribution);

    return GradeComparison(
      userGrade: userGrade,
      percentile: userPercentile,
      rank: userRank,
      averageGrade: distribution.averageLetterGrade,
      averagePercentage: distribution.averagePercentage,
      isAboveAverage: userGrade.percentage > distribution.averagePercentage,
    );
  }

  double _calculatePercentile(
      double userPercentage, GradeDistribution distribution) {
    // Calculate real percentile based on grade distribution
    if (distribution.totalParticipants == 0) {
      return 50.0; // Default if no peer data
    }

    // Count how many participants scored below the user
    int belowCount = 0;
    double totalGrades = 0;

    distribution.distribution.forEach((letterGrade, count) {
      final gradePercentage = _getPercentageForLetterGrade(letterGrade);
      totalGrades += count;

      if (gradePercentage < userPercentage) {
        belowCount += count;
      } else if (gradePercentage == userPercentage) {
        // For ties, add half the count
        belowCount += (count / 2).round();
      }
    });

    if (totalGrades == 0) return 50.0;

    // Calculate percentile: (number of values below) / (total values) * 100
    return (belowCount / totalGrades) * 100;
  }

  int _calculateRank(double userPercentage, GradeDistribution distribution) {
    // Calculate real rank based on grade distribution
    if (distribution.totalParticipants == 0) {
      return 1; // Default if no peer data
    }

    // Count how many participants scored above the user
    int aboveCount = 0;

    distribution.distribution.forEach((letterGrade, count) {
      final gradePercentage = _getPercentageForLetterGrade(letterGrade);

      if (gradePercentage > userPercentage) {
        aboveCount += count;
      }
    });

    // Rank is the number of people above + 1
    return aboveCount + 1;
  }

  /// Helper method to convert letter grade to approximate percentage
  double _getPercentageForLetterGrade(String letterGrade) {
    switch (letterGrade) {
      case 'A+':
        return 97.0;
      case 'A':
        return 93.0;
      case 'A-':
        return 90.0;
      case 'B+':
        return 87.0;
      case 'B':
        return 83.0;
      case 'B-':
        return 80.0;
      case 'C+':
        return 77.0;
      case 'C':
        return 73.0;
      case 'C-':
        return 70.0;
      case 'D+':
        return 67.0;
      case 'D':
        return 63.0;
      case 'D-':
        return 60.0;
      case 'F':
        return 50.0;
      default:
        return 75.0; // Default to C average
    }
  }

  List<GradeRecommendation> generateRecommendations(
      GradeResult grade, PerformanceMetrics metrics) {
    final recommendations = <GradeRecommendation>[];

    // Accuracy recommendations
    if (grade.percentage < 70) {
      recommendations.add(const GradeRecommendation(
        type: 'accuracy',
        title: 'Improve Accuracy',
        description:
            'Focus on understanding the material better before attempting questions.',
        priority: 'high',
        action: 'Review study materials and practice more questions.',
      ));
    } else if (grade.percentage < 80) {
      recommendations.add(const GradeRecommendation(
        type: 'accuracy',
        title: 'Good Progress',
        description:
            'You\'re doing well! Focus on the areas where you made mistakes.',
        priority: 'medium',
        action: 'Review incorrect answers and study those topics.',
      ));
    }

    // Time management recommendations
    if (metrics.timeEfficiency < 50) {
      recommendations.add(const GradeRecommendation(
        type: 'time',
        title: 'Time Management',
        description:
            'You\'re spending too much time on questions. Practice working faster.',
        priority: 'medium',
        action: 'Take timed practice tests to improve speed.',
      ));
    }

    // Consistency recommendations
    if (metrics.consistency < 60) {
      recommendations.add(const GradeRecommendation(
        type: 'consistency',
        title: 'Consistency',
        description:
            'Your performance varies significantly. Try to maintain steady focus.',
        priority: 'low',
        action: 'Practice regularly to build consistent habits.',
      ));
    }

    // Positive reinforcement
    if (grade.percentage >= 90) {
      recommendations.add(const GradeRecommendation(
        type: 'positive',
        title: 'Excellent Work!',
        description: 'Outstanding performance! Keep up the great work.',
        priority: 'low',
        action: 'Continue practicing to maintain your high level.',
      ));
    }

    return recommendations;
  }
}

class GradeResult {
  const GradeResult({
    required this.percentage,
    required this.letterGrade,
    required this.gradePoints,
    required this.performanceMetrics,
    required this.modifiers,
    required this.color,
    this.feedback,
    this.totalPoints,
    this.earnedPoints,
  });
  final double percentage;
  final String letterGrade;
  final double gradePoints;
  final PerformanceMetrics performanceMetrics;
  final List<GradeModifier> modifiers;
  final Color color;

  // NEW: Additional fields for enhanced grading
  final List<AnswerFeedback>? feedback;
  final double? totalPoints;
  final double? earnedPoints;
}

class PerformanceMetrics {
  const PerformanceMetrics({
    required this.accuracy,
    required this.timeEfficiency,
    required this.averageAnswerTime,
    required this.consistency,
    required this.difficulty,
  });
  final double accuracy;
  final double timeEfficiency;
  final double averageAnswerTime;
  final double consistency;
  final BattleDifficulty difficulty;
}

class GradeModifier {
  const GradeModifier({
    required this.type,
    required this.description,
    required this.impact,
    required this.positive,
  });
  final String type;
  final String description;
  final double impact;
  final bool positive;
}

class GradeDistribution {
  const GradeDistribution({
    required this.distribution,
    required this.averageGradePoints,
    required this.averagePercentage,
    required this.averageLetterGrade,
    required this.totalParticipants,
  });
  final Map<String, int> distribution;
  final double averageGradePoints;
  final double averagePercentage;
  final String averageLetterGrade;
  final int totalParticipants;
}

class GradeComparison {
  const GradeComparison({
    required this.userGrade,
    required this.percentile,
    required this.rank,
    required this.averageGrade,
    required this.averagePercentage,
    required this.isAboveAverage,
  });
  final GradeResult userGrade;
  final double percentile;
  final int rank;
  final String averageGrade;
  final double averagePercentage;
  final bool isAboveAverage;
}

class GradeRecommendation {
  const GradeRecommendation({
    required this.type,
    required this.title,
    required this.description,
    required this.priority,
    required this.action,
  });
  final String type;
  final String title;
  final String description;
  final String priority;
  final String action;
}

// Color class for Flutter
class Color {
  const Color(this.value);
  final int value;
}

// ==================== NEW CLASSES FOR ENHANCED GRADING ====================

/// Question types supported by the grading system
enum QuestionType {
  multipleChoice,
  trueFalse,
  text,
  shortAnswer,
  numeric,
  matching,
  essay,
}

/// Represents a user's answer to a question
class QuestionAnswer {
  final String questionId;
  final QuestionType questionType;
  final String userAnswer;
  final String correctAnswer;
  final int timeSpent; // in seconds

  const QuestionAnswer({
    required this.questionId,
    required this.questionType,
    required this.userAnswer,
    required this.correctAnswer,
    required this.timeSpent,
  });
}

/// Feedback for a single answer
class AnswerFeedback {
  final String questionId;
  final QuestionType questionType;
  final String userAnswer;
  final String correctAnswer;
  final double pointsEarned;
  final double pointsPossible;
  final bool isFullyCorrect;
  final bool isPartiallyCorrect;
  final String feedback;
  final List<String> strengths;
  final List<String> improvements;

  const AnswerFeedback({
    required this.questionId,
    required this.questionType,
    required this.userAnswer,
    required this.correctAnswer,
    required this.pointsEarned,
    required this.pointsPossible,
    required this.isFullyCorrect,
    required this.isPartiallyCorrect,
    required this.feedback,
    required this.strengths,
    required this.improvements,
  });

  double get percentageScore =>
      pointsPossible > 0 ? (pointsEarned / pointsPossible) * 100 : 0.0;
}

/// Rubric for grading with customizable criteria
class Rubric {
  final String id;
  final String name;
  final double totalPoints;
  final List<RubricCriterion> criteria;
  final List<String> keyTerms;
  final double numericTolerance; // For numeric answers (e.g., 0.01 = 1%)

  const Rubric({
    required this.id,
    required this.name,
    required this.totalPoints,
    this.criteria = const [],
    this.keyTerms = const [],
    this.numericTolerance = 0.01,
  });

  factory Rubric.standard({
    String name = 'Standard Rubric',
    double totalPoints = 1.0,
  }) {
    return Rubric(
      id: 'standard',
      name: name,
      totalPoints: totalPoints,
      criteria: [
        RubricCriterion(
          name: 'Accuracy',
          description: 'Answer correctness',
          points: totalPoints * 0.7,
        ),
        RubricCriterion(
          name: 'Completeness',
          description: 'Answer completeness',
          points: totalPoints * 0.3,
        ),
      ],
    );
  }
}

/// Individual criterion in a rubric
class RubricCriterion {
  final String name;
  final String description;
  final double points;

  const RubricCriterion({
    required this.name,
    required this.description,
    required this.points,
  });
}

/// Result of text answer grading
class TextGradingResult {
  final double score; // 0.0 to 1.0
  final String feedback;
  final List<String> strengths;
  final List<String> improvements;

  const TextGradingResult({
    required this.score,
    required this.feedback,
    required this.strengths,
    required this.improvements,
  });
}

/// Result of numeric answer grading
class NumericGradingResult {
  final bool isExact;
  final bool isWithinTolerance;
  final String feedback;

  const NumericGradingResult({
    required this.isExact,
    required this.isWithinTolerance,
    required this.feedback,
  });
}

/// Result of matching question grading
class MatchingGradingResult {
  final double score;
  final int correctMatches;
  final int incorrectMatches;
  final String feedback;

  const MatchingGradingResult({
    required this.score,
    required this.correctMatches,
    required this.incorrectMatches,
    required this.feedback,
  });
}

/// Result of AI essay grading
class EssayGradingResult {
  final double pointsEarned;
  final double maxPoints;
  final String feedback;
  final List<String> strengths;
  final List<String> improvements;
  final String assessment; // excellent|good|fair|poor

  const EssayGradingResult({
    required this.pointsEarned,
    required this.maxPoints,
    required this.feedback,
    required this.strengths,
    required this.improvements,
    required this.assessment,
  });

  double get percentage => (pointsEarned / maxPoints) * 100;
  bool get isPassing => percentage >= 70.0;
}

/// Enhanced grading result with detailed feedback
class GradingResult {
  const GradingResult({
    required this.percentage,
    required this.letterGrade,
    required this.gradePoints,
    required this.performanceMetrics,
    required this.modifiers,
    required this.color,
    this.feedback,
    this.totalPoints,
    this.earnedPoints,
    this.proctoringPenalty = 0.0,
    this.proctoringPenaltyDetails,
  });

  final double percentage;
  final String letterGrade;
  final double gradePoints;
  final PerformanceMetrics performanceMetrics;
  final List<GradeModifier> modifiers;
  final Color color;
  final List<AnswerFeedback>? feedback;
  final double? totalPoints;
  final double? earnedPoints;
  final double proctoringPenalty;
  final Map<String, dynamic>? proctoringPenaltyDetails;
}
