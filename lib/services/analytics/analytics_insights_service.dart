import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/analytics/analytics_models.dart';
import 'marketplace_analytics_service.dart';

/// Advanced Analytics Insights Service
/// Provides ML-powered predictions, goal tracking, comparative analysis, and trend detection
class AnalyticsInsightsService {
  final MarketplaceAnalyticsService _analyticsService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AnalyticsInsightsService(this._analyticsService);

  // ============================================================================
  // REVENUE PREDICTIONS (Linear Regression)
  // ============================================================================

  /// Predict future revenue using linear regression on historical data
  Future<RevenuePrediction> predictRevenue({
    required String userId,
    required int daysToPredict,
  }) async {
    // Get last 90 days of revenue data
    final endDate = DateTime.now();
    final startDate = endDate.subtract(const Duration(days: 90));
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);

    final revenueData = await _analyticsService.getCreatorRevenueAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );
    final revenueHistory = revenueData.revenueTimeSeries;

    if (revenueHistory.isEmpty) {
      return RevenuePrediction(
        predictedRevenue: 0,
        confidence: 0,
        predictionDate: endDate.add(Duration(days: daysToPredict)),
        basedOnDays: 0,
        trend: RevenueTrend.stable,
      );
    }

    // Convert to numerical data for regression
    final dataPoints = revenueHistory;
    final n = dataPoints.length;

    // Calculate linear regression: y = mx + b
    double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;

    for (int i = 0; i < n; i++) {
      final x = i.toDouble();
      final y = dataPoints[i].value;
      sumX += x;
      sumY += y;
      sumXY += x * y;
      sumX2 += x * x;
    }

    final m = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
    final b = (sumY - m * sumX) / n;

    // Predict future value
    final futureX = (n + daysToPredict).toDouble();
    final predictedRevenue = max(0.0, m * futureX + b);

    // Calculate R² (confidence)
    final meanY = sumY / n;
    double ssTotal = 0, ssResidual = 0;

    for (int i = 0; i < n; i++) {
      final y = dataPoints[i].value;
      final yPred = m * i + b;
      ssTotal += pow(y - meanY, 2);
      ssResidual += pow(y - yPred, 2);
    }

    final rSquared = 1 - (ssResidual / ssTotal);
    final confidence = (rSquared * 100).clamp(0, 100);

    // Determine trend
    final trend = m > 5
        ? RevenueTrend.growing
        : m < -5
            ? RevenueTrend.declining
            : RevenueTrend.stable;

    return RevenuePrediction(
      predictedRevenue: predictedRevenue,
      confidence: confidence.toDouble(),
      predictionDate: endDate.add(Duration(days: daysToPredict)),
      basedOnDays: n,
      trend: trend,
      growthRate: m,
    );
  }

  /// Get revenue forecast for multiple time periods
  Future<List<RevenueForecast>> getRevenueForecast({
    required String userId,
    required int weeksToForecast,
  }) async {
    final forecasts = <RevenueForecast>[];

    for (int week = 1; week <= weeksToForecast; week++) {
      final days = week * 7;
      final prediction =
          await predictRevenue(userId: userId, daysToPredict: days);

      forecasts.add(RevenueForecast(
        weekNumber: week,
        predictedRevenue: prediction.predictedRevenue,
        confidence: prediction.confidence,
        trend: prediction.trend,
      ));
    }

    return forecasts;
  }

  // ============================================================================
  // GOAL TRACKING
  // ============================================================================

  /// Create a revenue goal
  Future<String> createGoal({
    required String userId,
    required String title,
    required double targetValue,
    required GoalType type,
    required DateTime deadline,
    String? description,
  }) async {
    final goalRef = _firestore.collection('creator_goals').doc();

    final goal = {
      'goalId': goalRef.id,
      'userId': userId,
      'title': title,
      'description': description,
      'targetValue': targetValue,
      'currentValue': 0.0,
      'type': type.toString(),
      'deadline': Timestamp.fromDate(deadline),
      'status': GoalStatus.active.toString(),
      'createdAt': FieldValue.serverTimestamp(),
    };

    await goalRef.set(goal);
    return goalRef.id;
  }

  /// Get user's goals with progress
  Future<List<CreatorGoal>> getGoals(String userId) async {
    final snapshot = await _firestore
        .collection('creator_goals')
        .where('userId', isEqualTo: userId)
        .orderBy('deadline', descending: false)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return CreatorGoal(
        goalId: data['goalId'] as String,
        userId: userId,
        title: data['title'] as String,
        description: data['description'] as String?,
        targetValue: (data['targetValue'] as num).toDouble(),
        currentValue: (data['currentValue'] as num).toDouble(),
        type: GoalType.values.firstWhere((e) => e.toString() == data['type']),
        deadline: (data['deadline'] as Timestamp).toDate(),
        status:
            GoalStatus.values.firstWhere((e) => e.toString() == data['status']),
        createdAt: (data['createdAt'] as Timestamp).toDate(),
      );
    }).toList();
  }

  /// Update goal status manually
  Future<void> updateGoalStatus({
    required String goalId,
    required GoalStatus status,
  }) async {
    await _firestore.collection('creator_goals').doc(goalId).update({
      'status': status.toString(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Update goal progress automatically
  Future<void> updateGoalProgress(String userId) async {
    final goals = await getGoals(userId);
    final now = DateTime.now();
    final last30Days = now.subtract(const Duration(days: 30));

    for (final goal in goals) {
      if (goal.status != GoalStatus.active) continue;

      double currentValue = 0;

      final dateRange = AnalyticsDateRange(start: last30Days, end: now);

      switch (goal.type) {
        case GoalType.revenue:
          final revenue = await _analyticsService.getCreatorRevenueAnalytics(
            creatorId: userId,
            dateRange: dateRange,
          );
          currentValue = revenue.totalRevenue;
          break;

        case GoalType.students:
          final engagement =
              await _analyticsService.getCreatorEngagementAnalytics(
            creatorId: userId,
            dateRange: dateRange,
          );
          currentValue = engagement.totalStudents.toDouble();
          break;

        case GoalType.rating:
          final engagement =
              await _analyticsService.getCreatorEngagementAnalytics(
            creatorId: userId,
            dateRange: dateRange,
          );
          currentValue = engagement.averageRating;
          break;

        case GoalType.completionRate:
          final engagement =
              await _analyticsService.getCreatorEngagementAnalytics(
            creatorId: userId,
            dateRange: dateRange,
          );
          currentValue = engagement.averageCompletionRate;
          break;
      }

      // Update goal
      final status = currentValue >= goal.targetValue
          ? GoalStatus.completed
          : now.isAfter(goal.deadline)
              ? GoalStatus.expired
              : GoalStatus.active;

      await _firestore.collection('creator_goals').doc(goal.goalId).update({
        'currentValue': currentValue,
        'status': status.toString(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // ============================================================================
  // COMPARATIVE ANALYTICS
  // ============================================================================

  /// Compare creator performance against platform average
  Future<ComparativeAnalytics> getComparativeAnalytics({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);

    // Get creator's metrics
    final userRevenue = await _analyticsService.getCreatorRevenueAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );
    final userEngagement =
        await _analyticsService.getCreatorEngagementAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );

    // Get platform averages
    final platformAvg = await _getPlatformAverages(startDate, endDate);

    return ComparativeAnalytics(
      userId: userId,
      period:
          '${startDate.toString().split(' ')[0]} to ${endDate.toString().split(' ')[0]}',
      userRevenue: userRevenue.totalRevenue,
      platformAvgRevenue: platformAvg['revenue'] as double,
      revenuePercentile: _calculatePercentile(
          userRevenue.totalRevenue, platformAvg['revenue'] as double),
      userRating: userEngagement.averageRating,
      platformAvgRating: platformAvg['rating'] as double,
      ratingPercentile: _calculatePercentile(
          userEngagement.averageRating, platformAvg['rating'] as double),
      userStudents: userEngagement.totalStudents,
      platformAvgStudents: (platformAvg['students'] as num).toInt(),
      studentPercentile: _calculatePercentile(
          userEngagement.totalStudents.toDouble(),
          (platformAvg['students'] as num).toDouble()),
      userCompletionRate: userEngagement.averageCompletionRate,
      platformAvgCompletionRate: platformAvg['completionRate'] as double,
      completionPercentile: _calculatePercentile(
          userEngagement.averageCompletionRate,
          platformAvg['completionRate'] as double),
    );
  }

  Future<Map<String, dynamic>> _getPlatformAverages(
      DateTime startDate, DateTime endDate) async {
    // Query all creator analytics for period
    final snapshot = await _firestore
        .collection('creator_analytics')
        .where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .get();

    if (snapshot.docs.isEmpty) {
      return {
        'revenue': 0.0,
        'rating': 0.0,
        'students': 0,
        'completionRate': 0.0,
      };
    }

    double totalRevenue = 0;
    double totalRating = 0;
    int totalStudents = 0;
    double totalCompletionRate = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      totalRevenue += (data['totalRevenue'] as num?)?.toDouble() ?? 0;
      totalRating += (data['averageRating'] as num?)?.toDouble() ?? 0;
      totalStudents += (data['totalStudents'] as num?)?.toInt() ?? 0;
      totalCompletionRate += (data['completionRate'] as num?)?.toDouble() ?? 0;
    }

    final count = snapshot.docs.length;

    return {
      'revenue': totalRevenue / count,
      'rating': totalRating / count,
      'students': totalStudents ~/ count,
      'completionRate': totalCompletionRate / count,
    };
  }

  double _calculatePercentile(double value, double average) {
    if (average == 0) return 50.0;
    final percentile = ((value / average) * 50).clamp(0, 100);
    return percentile.toDouble();
  }

  // ============================================================================
  // TREND ANALYSIS
  // ============================================================================

  /// Detect trends and patterns in analytics data
  Future<List<TrendInsight>> analyzeTrends({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final insights = <TrendInsight>[];

    // Revenue trend
    final revenueTrend = await _analyzeRevenueTrend(userId, startDate, endDate);
    if (revenueTrend != null) insights.add(revenueTrend);

    // Student growth trend
    final studentTrend = await _analyzeStudentTrend(userId, startDate, endDate);
    if (studentTrend != null) insights.add(studentTrend);

    // Rating trend
    final ratingTrend = await _analyzeRatingTrend(userId, startDate, endDate);
    if (ratingTrend != null) insights.add(ratingTrend);

    // Engagement pattern
    final engagementPattern =
        await _analyzeEngagementPattern(userId, startDate, endDate);
    if (engagementPattern != null) insights.add(engagementPattern);

    return insights;
  }

  Future<TrendInsight?> _analyzeRevenueTrend(
      String userId, DateTime startDate, DateTime endDate) async {
    final prediction = await predictRevenue(userId: userId, daysToPredict: 30);

    if (prediction.basedOnDays < 7) return null;

    String message;
    InsightSeverity severity;

    if (prediction.trend == RevenueTrend.growing &&
        prediction.growthRate! > 10) {
      message =
          'Revenue growing strongly at ${prediction.growthRate!.toStringAsFixed(1)}\$/day';
      severity = InsightSeverity.positive;
    } else if (prediction.trend == RevenueTrend.declining &&
        prediction.growthRate! < -5) {
      message =
          'Revenue declining at ${prediction.growthRate!.abs().toStringAsFixed(1)}\$/day - action needed';
      severity = InsightSeverity.warning;
    } else {
      message =
          'Revenue stable with confidence ${prediction.confidence.toStringAsFixed(0)}%';
      severity = InsightSeverity.info;
    }

    return TrendInsight(
      category: 'Revenue',
      message: message,
      severity: severity,
      timestamp: DateTime.now(),
      actionable: prediction.trend == RevenueTrend.declining,
    );
  }

  Future<TrendInsight?> _analyzeStudentTrend(
      String userId, DateTime startDate, DateTime endDate) async {
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);
    final engagement = await _analyticsService.getCreatorEngagementAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );

    if (engagement.totalStudents == 0) return null;

    final activePercentage =
        (engagement.activeStudents / engagement.totalStudents * 100);

    String message;
    InsightSeverity severity;

    if (activePercentage > 70) {
      message =
          '${activePercentage.toStringAsFixed(0)}% of students active - excellent engagement!';
      severity = InsightSeverity.positive;
    } else if (activePercentage < 30) {
      message =
          'Only ${activePercentage.toStringAsFixed(0)}% students active - improve content engagement';
      severity = InsightSeverity.warning;
    } else {
      message = '${activePercentage.toStringAsFixed(0)}% of students active';
      severity = InsightSeverity.info;
    }

    return TrendInsight(
      category: 'Engagement',
      message: message,
      severity: severity,
      timestamp: DateTime.now(),
      actionable: activePercentage < 30,
    );
  }

  Future<TrendInsight?> _analyzeRatingTrend(
      String userId, DateTime startDate, DateTime endDate) async {
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);
    final engagement = await _analyticsService.getCreatorEngagementAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );

    if (engagement.totalReviews == 0) return null;

    String message;
    InsightSeverity severity;

    if (engagement.averageRating >= 4.5) {
      message =
          'Excellent rating of ${engagement.averageRating.toStringAsFixed(1)}/5.0 across ${engagement.totalReviews} reviews';
      severity = InsightSeverity.positive;
    } else if (engagement.averageRating < 3.5) {
      message =
          'Low rating of ${engagement.averageRating.toStringAsFixed(1)}/5.0 - review feedback';
      severity = InsightSeverity.warning;
    } else {
      message =
          'Rating: ${engagement.averageRating.toStringAsFixed(1)}/5.0 (${engagement.totalReviews} reviews)';
      severity = InsightSeverity.info;
    }

    return TrendInsight(
      category: 'Quality',
      message: message,
      severity: severity,
      timestamp: DateTime.now(),
      actionable: engagement.averageRating < 3.5,
    );
  }

  Future<TrendInsight?> _analyzeEngagementPattern(
      String userId, DateTime startDate, DateTime endDate) async {
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);
    final engagement = await _analyticsService.getCreatorEngagementAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );

    if (engagement.totalStudents == 0) return null;

    final completionRate = engagement.averageCompletionRate;

    String message;
    InsightSeverity severity;

    if (completionRate >= 70) {
      message =
          '${completionRate.toStringAsFixed(0)}% completion rate - great course structure!';
      severity = InsightSeverity.positive;
    } else if (completionRate < 30) {
      message =
          'Low ${completionRate.toStringAsFixed(0)}% completion - simplify content';
      severity = InsightSeverity.warning;
    } else {
      message = '${completionRate.toStringAsFixed(0)}% completion rate';
      severity = InsightSeverity.info;
    }

    return TrendInsight(
      category: 'Completion',
      message: message,
      severity: severity,
      timestamp: DateTime.now(),
      actionable: completionRate < 30,
    );
  }

  // ============================================================================
  // ACHIEVEMENT MILESTONES
  // ============================================================================

  /// Check and award analytics-based achievements
  Future<List<AnalyticsAchievement>> checkAchievements(String userId) async {
    final achievements = <AnalyticsAchievement>[];
    final now = DateTime.now();
    final last30Days = now.subtract(const Duration(days: 30));
    final dateRange = AnalyticsDateRange(start: last30Days, end: now);

    final revenue = await _analyticsService.getCreatorRevenueAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );
    final engagement = await _analyticsService.getCreatorEngagementAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );

    // Revenue milestones (LP - Learning Points)
    if (revenue.totalRevenue >= 1000 && revenue.totalRevenue < 5000) {
      achievements.add(AnalyticsAchievement(
        id: 'first_1k',
        title: 'First 1,000 LP',
        description: 'Earned your first 1,000 LP in revenue!',
        icon: '💰',
        unlockedAt: now,
      ));
    }
    if (revenue.totalRevenue >= 5000) {
      achievements.add(AnalyticsAchievement(
        id: 'first_5k',
        title: 'Revenue Champion',
        description: 'Reached 5,000 LP in revenue!',
        icon: '🏆',
        unlockedAt: now,
      ));
    }

    // Student milestones
    if (engagement.totalStudents >= 100 && engagement.totalStudents < 500) {
      achievements.add(AnalyticsAchievement(
        id: 'first_100_students',
        title: 'Century Club',
        description: '100 students enrolled in your courses!',
        icon: '👥',
        unlockedAt: now,
      ));
    }
    if (engagement.totalStudents >= 500) {
      achievements.add(AnalyticsAchievement(
        id: 'first_500_students',
        title: 'Popular Educator',
        description: 'Over 500 students taught!',
        icon: '🎓',
        unlockedAt: now,
      ));
    }

    // Quality milestones
    if (engagement.averageRating >= 4.5 && engagement.totalReviews >= 50) {
      achievements.add(AnalyticsAchievement(
        id: 'quality_master',
        title: 'Quality Master',
        description: 'Maintained 4.5+ rating with 50+ reviews!',
        icon: '⭐',
        unlockedAt: now,
      ));
    }

    // Completion milestone
    if (engagement.averageCompletionRate >= 80) {
      achievements.add(AnalyticsAchievement(
        id: 'completion_pro',
        title: 'Completion Pro',
        description: '80%+ course completion rate!',
        icon: '✅',
        unlockedAt: now,
      ));
    }

    return achievements;
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

enum RevenueTrend { growing, declining, stable }

enum GoalType { revenue, students, rating, completionRate }

enum GoalStatus { active, completed, expired, cancelled }

enum InsightSeverity { positive, warning, info, critical }

class RevenuePrediction {
  final double predictedRevenue;
  final double confidence;
  final DateTime predictionDate;
  final int basedOnDays;
  final RevenueTrend trend;
  final double? growthRate;

  RevenuePrediction({
    required this.predictedRevenue,
    required this.confidence,
    required this.predictionDate,
    required this.basedOnDays,
    required this.trend,
    this.growthRate,
  });
}

class RevenueForecast {
  final int weekNumber;
  final double predictedRevenue;
  final double confidence;
  final RevenueTrend trend;

  RevenueForecast({
    required this.weekNumber,
    required this.predictedRevenue,
    required this.confidence,
    required this.trend,
  });
}

class CreatorGoal {
  final String goalId;
  final String userId;
  final String title;
  final String? description;
  final double targetValue;
  final double currentValue;
  final GoalType type;
  final DateTime deadline;
  final GoalStatus status;
  final DateTime createdAt;

  CreatorGoal({
    required this.goalId,
    required this.userId,
    required this.title,
    this.description,
    required this.targetValue,
    required this.currentValue,
    required this.type,
    required this.deadline,
    required this.status,
    required this.createdAt,
  });

  double get progress => (currentValue / targetValue * 100).clamp(0, 100);
  bool get isCompleted => status == GoalStatus.completed;
  bool get isExpired => status == GoalStatus.expired;
  bool get isActive => status == GoalStatus.active;
}

class ComparativeAnalytics {
  final String userId;
  final String period;
  final double userRevenue;
  final double platformAvgRevenue;
  final double revenuePercentile;
  final double userRating;
  final double platformAvgRating;
  final double ratingPercentile;
  final int userStudents;
  final int platformAvgStudents;
  final double studentPercentile;
  final double userCompletionRate;
  final double platformAvgCompletionRate;
  final double completionPercentile;

  ComparativeAnalytics({
    required this.userId,
    required this.period,
    required this.userRevenue,
    required this.platformAvgRevenue,
    required this.revenuePercentile,
    required this.userRating,
    required this.platformAvgRating,
    required this.ratingPercentile,
    required this.userStudents,
    required this.platformAvgStudents,
    required this.studentPercentile,
    required this.userCompletionRate,
    required this.platformAvgCompletionRate,
    required this.completionPercentile,
  });
}

class TrendInsight {
  final String category;
  final String message;
  final InsightSeverity severity;
  final DateTime timestamp;
  final bool actionable;

  TrendInsight({
    required this.category,
    required this.message,
    required this.severity,
    required this.timestamp,
    required this.actionable,
  });
}

class AnalyticsAchievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final DateTime unlockedAt;

  AnalyticsAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unlockedAt,
  });
}
