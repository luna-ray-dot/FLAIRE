import 'dart:math';
import '../models/enhanced_battle.dart';

class GradingService {
  factory GradingService() => _instance;
  GradingService._internal();
  static final GradingService _instance = GradingService._internal();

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
    // This would need actual grade data to calculate properly
    // For now, return a mock percentile
    if (userPercentage >= 90) return 95.0;
    if (userPercentage >= 80) return 80.0;
    if (userPercentage >= 70) return 60.0;
    if (userPercentage >= 60) return 40.0;
    return 20.0;
  }

  int _calculateRank(double userPercentage, GradeDistribution distribution) {
    // This would need actual grade data to calculate properly
    // For now, return a mock rank
    if (userPercentage >= 90) return 1;
    if (userPercentage >= 80) return 2;
    if (userPercentage >= 70) return 3;
    if (userPercentage >= 60) return 4;
    return 5;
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
  });
  final double percentage;
  final String letterGrade;
  final double gradePoints;
  final PerformanceMetrics performanceMetrics;
  final List<GradeModifier> modifiers;
  final Color color;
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
