import '../models/battle_statistics.dart'; // For BattleResult enum

/// Complete replay data for a single battle
class BattleReplay {
  const BattleReplay({
    required this.battleId,
    required this.userId,
    required this.opponentId,
    required this.opponentName,
    this.opponentPhotoURL,
    required this.completedAt,
    required this.subject,
    required this.difficulty,
    required this.myFinalScore,
    required this.opponentFinalScore,
    required this.result,
    required this.questions,
    required this.statistics,
  });

  final String battleId;
  final String userId;
  final String opponentId;
  final String opponentName;
  final String? opponentPhotoURL;
  final DateTime completedAt;
  final String subject;
  final String difficulty;
  final int myFinalScore;
  final int opponentFinalScore;
  final BattleResult result;
  final List<ReplayQuestion> questions;
  final ReplayStatistics statistics;

  /// Calculate current position in the battle (for scrubber)
  double getProgressPercentage(int currentQuestionIndex) {
    if (questions.isEmpty) return 0.0;
    return (currentQuestionIndex / questions.length) * 100;
  }

  /// Get formatted result text
  String get resultText {
    switch (result) {
      case BattleResult.win:
        return 'Victory! 🎉';
      case BattleResult.loss:
        return 'Defeat';
      case BattleResult.draw:
        return 'Draw';
    }
  }

  /// Get score difference
  int get scoreDifference => (myFinalScore - opponentFinalScore).abs();

  /// Duration (if stored in statistics)
  Duration? get battleDuration {
    if (statistics.totalTimeSpent != null && statistics.totalTimeSpent! > 0) {
      return Duration(milliseconds: statistics.totalTimeSpent!);
    }
    return null;
  }
}

/// Individual question in the replay
class ReplayQuestion {
  const ReplayQuestion({
    required this.questionNumber,
    required this.questionId,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    this.myAnswer,
    this.opponentAnswer,
    required this.explanation,
    this.hint,
    this.myResponseTime,
    this.opponentResponseTime,
    required this.points,
    this.myScoreAfter,
    this.opponentScoreAfter,
  });

  final int questionNumber; // 1-indexed for display
  final String questionId;
  final String questionText;
  final List<String> options;
  final String correctAnswer;
  final String? myAnswer;
  final String? opponentAnswer;
  final String explanation;
  final String? hint;
  final int? myResponseTime; // milliseconds
  final int? opponentResponseTime; // milliseconds
  final int points;
  final int? myScoreAfter; // Score after this question
  final int? opponentScoreAfter;

  /// Was my answer correct?
  bool get myCorrect => myAnswer == correctAnswer;

  /// Was opponent's answer correct?
  bool get opponentCorrect => opponentAnswer == correctAnswer;

  /// Did I answer (vs timeout)?
  bool get iAnswered => myAnswer != null;

  /// Did opponent answer?
  bool get opponentAnswered => opponentAnswer != null;

  /// Who was faster? (if both answered)
  FastestPlayer? get fastestPlayer {
    if (myResponseTime == null || opponentResponseTime == null) {
      return null;
    }
    if (myResponseTime! < opponentResponseTime!) {
      return FastestPlayer.me;
    } else if (opponentResponseTime! < myResponseTime!) {
      return FastestPlayer.opponent;
    }
    return FastestPlayer.tie;
  }

  /// Time difference between players
  int? get timeDifference {
    if (myResponseTime == null || opponentResponseTime == null) {
      return null;
    }
    return (myResponseTime! - opponentResponseTime!).abs();
  }

  /// Performance annotation for this question
  String get performanceAnnotation {
    if (!iAnswered) return 'No answer ⏱️';
    if (!myCorrect) return 'Incorrect ❌';

    if (fastestPlayer == FastestPlayer.me) {
      return 'Correct & Fastest! ⚡';
    } else if (fastestPlayer == FastestPlayer.opponent) {
      return 'Correct ✓';
    }
    return 'Correct ✓';
  }

  /// Get option index for a given answer
  int? getOptionIndex(String? answer) {
    if (answer == null) return null;
    return options.indexOf(answer);
  }

  /// Is this option the correct answer?
  bool isCorrectOption(String option) {
    return option == correctAnswer;
  }

  /// Is this option my answer?
  bool isMyAnswer(String option) {
    return option == myAnswer;
  }

  /// Is this option opponent's answer?
  bool isOpponentAnswer(String option) {
    return option == opponentAnswer;
  }
}

/// Statistical summary of the replay
class ReplayStatistics {
  const ReplayStatistics({
    required this.totalQuestions,
    required this.myCorrect,
    required this.opponentCorrect,
    required this.myAccuracy,
    required this.opponentAccuracy,
    required this.myAverageTime,
    required this.opponentAverageTime,
    required this.questionsWhereIWasFaster,
    required this.questionsWhereOpponentWasFaster,
    required this.myScoreProgression,
    required this.opponentScoreProgression,
    this.totalTimeSpent,
    this.myTimedOut,
    this.opponentTimedOut,
  });

  final int totalQuestions;
  final int myCorrect;
  final int opponentCorrect;
  final double myAccuracy;
  final double opponentAccuracy;
  final int myAverageTime; // milliseconds
  final int opponentAverageTime; // milliseconds
  final int questionsWhereIWasFaster;
  final int questionsWhereOpponentWasFaster;
  final List<int> myScoreProgression; // Score after each question
  final List<int> opponentScoreProgression;
  final int? totalTimeSpent; // Total battle duration in ms
  final int? myTimedOut; // Number of timeouts
  final int? opponentTimedOut;

  /// My incorrect answers
  int get myIncorrect => totalQuestions - myCorrect;

  /// Opponent's incorrect answers
  int get opponentIncorrect => totalQuestions - opponentCorrect;

  /// Accuracy difference
  double get accuracyDifference => (myAccuracy - opponentAccuracy).abs();

  /// Average time difference
  int get averageTimeDifference => (myAverageTime - opponentAverageTime).abs();

  /// Was I faster overall?
  bool get iWasFasterOverall => myAverageTime < opponentAverageTime;

  /// Was I more accurate?
  bool get iWasMoreAccurate => myAccuracy > opponentAccuracy;

  /// Get insights based on performance
  List<String> getInsights() {
    final insights = <String>[];

    // Accuracy insights
    if (myAccuracy == 100.0) {
      insights
          .add('🎯 Perfect accuracy! You answered all questions correctly.');
    } else if (myAccuracy >= opponentAccuracy + 10) {
      insights
          .add('🎯 You were significantly more accurate than your opponent.');
    } else if (opponentAccuracy >= myAccuracy + 10) {
      insights.add(
          '📚 Your opponent was more accurate. Review the questions to improve.');
    }

    // Speed insights
    if (questionsWhereIWasFaster > questionsWhereOpponentWasFaster) {
      insights.add('⚡ You were faster on most questions!');
    } else if (questionsWhereOpponentWasFaster > questionsWhereIWasFaster) {
      insights.add('🐢 Focus on answering faster while maintaining accuracy.');
    }

    // Timeout insights
    if (myTimedOut != null && myTimedOut! > 0) {
      insights.add(
          '⏱️ You timed out on $myTimedOut question${myTimedOut! > 1 ? 's' : ''}. Try to answer faster.');
    }

    // Overall performance
    if (myAccuracy >= 80.0 && iWasFasterOverall) {
      insights.add(
          '🌟 Excellent performance! Great balance of speed and accuracy.');
    } else if (myAccuracy < 50.0) {
      insights.add(
          '📖 Consider reviewing this topic to improve your understanding.');
    }

    return insights;
  }

  /// Format average time for display
  String formatAverageTime(int milliseconds) {
    final seconds = milliseconds / 1000;
    return '${seconds.toStringAsFixed(1)}s';
  }
}

/// Enum for who was fastest on a question
enum FastestPlayer {
  me,
  opponent,
  tie,
}

/// Replay filter options
enum ReplayFilter {
  all,
  correct,
  incorrect,
  faster,
  slower,
}

extension ReplayFilterExtension on ReplayFilter {
  String get displayName {
    switch (this) {
      case ReplayFilter.all:
        return 'All Questions';
      case ReplayFilter.correct:
        return 'Correct';
      case ReplayFilter.incorrect:
        return 'Incorrect';
      case ReplayFilter.faster:
        return 'Faster';
      case ReplayFilter.slower:
        return 'Slower';
    }
  }

  bool applies(ReplayQuestion question) {
    switch (this) {
      case ReplayFilter.all:
        return true;
      case ReplayFilter.correct:
        return question.myCorrect;
      case ReplayFilter.incorrect:
        return !question.myCorrect && question.iAnswered;
      case ReplayFilter.faster:
        return question.fastestPlayer == FastestPlayer.me;
      case ReplayFilter.slower:
        return question.fastestPlayer == FastestPlayer.opponent;
    }
  }
}
