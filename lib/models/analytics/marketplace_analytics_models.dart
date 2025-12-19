// Marketplace Analytics Data Models
// Comprehensive analytics for creators and platform

import 'analytics_models.dart';

/// Creator revenue analytics
class CreatorRevenueAnalytics {
  final String creatorId;
  final AnalyticsDateRange dateRange;
  final DateTime generatedAt;

  // Revenue metrics
  final double totalRevenue;
  final double courseRevenue;
  final double bundleRevenue;
  final double tipRevenue;
  final double previousPeriodRevenue;

  // Transaction metrics
  final int totalTransactions;
  final double averageOrderValue;
  final List<TimeSeriesDataPoint> revenueTimeSeries;

  // Product performance
  final List<TopPerformer> topCourses;
  final List<TopPerformer> topBundles;
  final List<PercentageDistribution> revenueByCategory;

  // Trends
  final MetricWithTrend revenueTrend;
  final MetricWithTrend transactionTrend;
  final MetricWithTrend aovTrend;

  const CreatorRevenueAnalytics({
    required this.creatorId,
    required this.dateRange,
    required this.generatedAt,
    required this.totalRevenue,
    required this.courseRevenue,
    required this.bundleRevenue,
    required this.tipRevenue,
    required this.previousPeriodRevenue,
    required this.totalTransactions,
    required this.averageOrderValue,
    required this.revenueTimeSeries,
    required this.topCourses,
    required this.topBundles,
    required this.revenueByCategory,
    required this.revenueTrend,
    required this.transactionTrend,
    required this.aovTrend,
  });

  Map<String, dynamic> toMap() {
    return {
      'creatorId': creatorId,
      'dateRange': dateRange.toMap(),
      'generatedAt': generatedAt.toIso8601String(),
      'totalRevenue': totalRevenue,
      'courseRevenue': courseRevenue,
      'bundleRevenue': bundleRevenue,
      'tipRevenue': tipRevenue,
      'previousPeriodRevenue': previousPeriodRevenue,
      'totalTransactions': totalTransactions,
      'averageOrderValue': averageOrderValue,
      'revenueTimeSeries': revenueTimeSeries.map((p) => p.toMap()).toList(),
      'topCourses': topCourses.map((p) => p.toMap()).toList(),
      'topBundles': topBundles.map((p) => p.toMap()).toList(),
      'revenueByCategory': revenueByCategory.map((d) => d.toMap()).toList(),
      'revenueTrend': revenueTrend.toMap(),
      'transactionTrend': transactionTrend.toMap(),
      'aovTrend': aovTrend.toMap(),
    };
  }

  factory CreatorRevenueAnalytics.fromMap(Map<String, dynamic> map) {
    return CreatorRevenueAnalytics(
      creatorId: map['creatorId'],
      dateRange: AnalyticsDateRange.fromMap(map['dateRange']),
      generatedAt: DateTime.parse(map['generatedAt']),
      totalRevenue: (map['totalRevenue'] as num).toDouble(),
      courseRevenue: (map['courseRevenue'] as num).toDouble(),
      bundleRevenue: (map['bundleRevenue'] as num).toDouble(),
      tipRevenue: (map['tipRevenue'] as num).toDouble(),
      previousPeriodRevenue: (map['previousPeriodRevenue'] as num).toDouble(),
      totalTransactions: map['totalTransactions'],
      averageOrderValue: (map['averageOrderValue'] as num).toDouble(),
      revenueTimeSeries: (map['revenueTimeSeries'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
      topCourses: (map['topCourses'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      topBundles: (map['topBundles'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      revenueByCategory: (map['revenueByCategory'] as List)
          .map((d) => PercentageDistribution.fromMap(d))
          .toList(),
      revenueTrend: MetricWithTrend.fromMap(map['revenueTrend']),
      transactionTrend: MetricWithTrend.fromMap(map['transactionTrend']),
      aovTrend: MetricWithTrend.fromMap(map['aovTrend']),
    );
  }
}

/// Creator engagement analytics
class CreatorEngagementAnalytics {
  final String creatorId;
  final AnalyticsDateRange dateRange;
  final DateTime generatedAt;

  // Engagement metrics
  final int totalStudents;
  final int newStudents;
  final int activeStudents;
  final double studentRetentionRate;
  final int totalCourseViews;
  final int totalCompletions;
  final double averageCompletionRate;

  // Interaction metrics
  final int totalReviews;
  final double averageRating;
  final int totalQuestions;
  final int totalComments;
  final double responseRate;
  final double averageResponseTime; // hours

  // Content performance
  final List<TopPerformer> mostViewedCourses;
  final List<TopPerformer> highestRatedCourses;
  final List<TopPerformer> mostCompletedCourses;

  // Trends
  final MetricWithTrend studentsTrend;
  final MetricWithTrend engagementTrend;
  final MetricWithTrend ratingTrend;
  final List<TimeSeriesDataPoint> viewsTimeSeries;
  final List<TimeSeriesDataPoint> enrollmentsTimeSeries;

  const CreatorEngagementAnalytics({
    required this.creatorId,
    required this.dateRange,
    required this.generatedAt,
    required this.totalStudents,
    required this.newStudents,
    required this.activeStudents,
    required this.studentRetentionRate,
    required this.totalCourseViews,
    required this.totalCompletions,
    required this.averageCompletionRate,
    required this.totalReviews,
    required this.averageRating,
    required this.totalQuestions,
    required this.totalComments,
    required this.responseRate,
    required this.averageResponseTime,
    required this.mostViewedCourses,
    required this.highestRatedCourses,
    required this.mostCompletedCourses,
    required this.studentsTrend,
    required this.engagementTrend,
    required this.ratingTrend,
    required this.viewsTimeSeries,
    required this.enrollmentsTimeSeries,
  });

  Map<String, dynamic> toMap() {
    return {
      'creatorId': creatorId,
      'dateRange': dateRange.toMap(),
      'generatedAt': generatedAt.toIso8601String(),
      'totalStudents': totalStudents,
      'newStudents': newStudents,
      'activeStudents': activeStudents,
      'studentRetentionRate': studentRetentionRate,
      'totalCourseViews': totalCourseViews,
      'totalCompletions': totalCompletions,
      'averageCompletionRate': averageCompletionRate,
      'totalReviews': totalReviews,
      'averageRating': averageRating,
      'totalQuestions': totalQuestions,
      'totalComments': totalComments,
      'responseRate': responseRate,
      'averageResponseTime': averageResponseTime,
      'mostViewedCourses': mostViewedCourses.map((p) => p.toMap()).toList(),
      'highestRatedCourses': highestRatedCourses.map((p) => p.toMap()).toList(),
      'mostCompletedCourses':
          mostCompletedCourses.map((p) => p.toMap()).toList(),
      'studentsTrend': studentsTrend.toMap(),
      'engagementTrend': engagementTrend.toMap(),
      'ratingTrend': ratingTrend.toMap(),
      'viewsTimeSeries': viewsTimeSeries.map((p) => p.toMap()).toList(),
      'enrollmentsTimeSeries':
          enrollmentsTimeSeries.map((p) => p.toMap()).toList(),
    };
  }

  factory CreatorEngagementAnalytics.fromMap(Map<String, dynamic> map) {
    return CreatorEngagementAnalytics(
      creatorId: map['creatorId'],
      dateRange: AnalyticsDateRange.fromMap(map['dateRange']),
      generatedAt: DateTime.parse(map['generatedAt']),
      totalStudents: map['totalStudents'],
      newStudents: map['newStudents'],
      activeStudents: map['activeStudents'],
      studentRetentionRate: (map['studentRetentionRate'] as num).toDouble(),
      totalCourseViews: map['totalCourseViews'],
      totalCompletions: map['totalCompletions'],
      averageCompletionRate: (map['averageCompletionRate'] as num).toDouble(),
      totalReviews: map['totalReviews'],
      averageRating: (map['averageRating'] as num).toDouble(),
      totalQuestions: map['totalQuestions'],
      totalComments: map['totalComments'],
      responseRate: (map['responseRate'] as num).toDouble(),
      averageResponseTime: (map['averageResponseTime'] as num).toDouble(),
      mostViewedCourses: (map['mostViewedCourses'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      highestRatedCourses: (map['highestRatedCourses'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      mostCompletedCourses: (map['mostCompletedCourses'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      studentsTrend: MetricWithTrend.fromMap(map['studentsTrend']),
      engagementTrend: MetricWithTrend.fromMap(map['engagementTrend']),
      ratingTrend: MetricWithTrend.fromMap(map['ratingTrend']),
      viewsTimeSeries: (map['viewsTimeSeries'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
      enrollmentsTimeSeries: (map['enrollmentsTimeSeries'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
    );
  }
}

/// Platform-wide marketplace analytics
class PlatformMarketplaceAnalytics {
  final AnalyticsDateRange dateRange;
  final DateTime generatedAt;

  // Revenue metrics
  final double totalGrossRevenue;
  final double totalNetRevenue; // After creator payouts
  final double platformFees;
  final double processingFees;
  final MetricWithTrend revenueTrend;

  // Transaction metrics
  final int totalTransactions;
  final double averageTransactionValue;
  final int refundCount;
  final double refundRate;
  final MetricWithTrend transactionTrend;

  // Product metrics
  final int totalCoursesListed;
  final int activeCourses;
  final int totalBundlesListed;
  final int activeBundles;
  final List<TopPerformer> topSellingCourses;
  final List<TopPerformer> topSellingBundles;

  // Creator metrics
  final int totalCreators;
  final int activeCreators;
  final List<TopPerformer> topEarningCreators;
  final List<TopPerformer> topRatedCreators;

  // Category performance
  final List<PercentageDistribution> revenueByCategory;
  final List<PercentageDistribution> salesByCategory;

  // Time series
  final List<TimeSeriesDataPoint> revenueTimeSeries;
  final List<TimeSeriesDataPoint> transactionsTimeSeries;
  final List<TimeSeriesDataPoint> newListingsTimeSeries;

  const PlatformMarketplaceAnalytics({
    required this.dateRange,
    required this.generatedAt,
    required this.totalGrossRevenue,
    required this.totalNetRevenue,
    required this.platformFees,
    required this.processingFees,
    required this.revenueTrend,
    required this.totalTransactions,
    required this.averageTransactionValue,
    required this.refundCount,
    required this.refundRate,
    required this.transactionTrend,
    required this.totalCoursesListed,
    required this.activeCourses,
    required this.totalBundlesListed,
    required this.activeBundles,
    required this.topSellingCourses,
    required this.topSellingBundles,
    required this.totalCreators,
    required this.activeCreators,
    required this.topEarningCreators,
    required this.topRatedCreators,
    required this.revenueByCategory,
    required this.salesByCategory,
    required this.revenueTimeSeries,
    required this.transactionsTimeSeries,
    required this.newListingsTimeSeries,
  });

  Map<String, dynamic> toMap() {
    return {
      'dateRange': dateRange.toMap(),
      'generatedAt': generatedAt.toIso8601String(),
      'totalGrossRevenue': totalGrossRevenue,
      'totalNetRevenue': totalNetRevenue,
      'platformFees': platformFees,
      'processingFees': processingFees,
      'revenueTrend': revenueTrend.toMap(),
      'totalTransactions': totalTransactions,
      'averageTransactionValue': averageTransactionValue,
      'refundCount': refundCount,
      'refundRate': refundRate,
      'transactionTrend': transactionTrend.toMap(),
      'totalCoursesListed': totalCoursesListed,
      'activeCourses': activeCourses,
      'totalBundlesListed': totalBundlesListed,
      'activeBundles': activeBundles,
      'topSellingCourses': topSellingCourses.map((p) => p.toMap()).toList(),
      'topSellingBundles': topSellingBundles.map((p) => p.toMap()).toList(),
      'totalCreators': totalCreators,
      'activeCreators': activeCreators,
      'topEarningCreators': topEarningCreators.map((p) => p.toMap()).toList(),
      'topRatedCreators': topRatedCreators.map((p) => p.toMap()).toList(),
      'revenueByCategory': revenueByCategory.map((d) => d.toMap()).toList(),
      'salesByCategory': salesByCategory.map((d) => d.toMap()).toList(),
      'revenueTimeSeries': revenueTimeSeries.map((p) => p.toMap()).toList(),
      'transactionsTimeSeries':
          transactionsTimeSeries.map((p) => p.toMap()).toList(),
      'newListingsTimeSeries':
          newListingsTimeSeries.map((p) => p.toMap()).toList(),
    };
  }

  factory PlatformMarketplaceAnalytics.fromMap(Map<String, dynamic> map) {
    return PlatformMarketplaceAnalytics(
      dateRange: AnalyticsDateRange.fromMap(map['dateRange']),
      generatedAt: DateTime.parse(map['generatedAt']),
      totalGrossRevenue: (map['totalGrossRevenue'] as num).toDouble(),
      totalNetRevenue: (map['totalNetRevenue'] as num).toDouble(),
      platformFees: (map['platformFees'] as num).toDouble(),
      processingFees: (map['processingFees'] as num).toDouble(),
      revenueTrend: MetricWithTrend.fromMap(map['revenueTrend']),
      totalTransactions: map['totalTransactions'],
      averageTransactionValue:
          (map['averageTransactionValue'] as num).toDouble(),
      refundCount: map['refundCount'],
      refundRate: (map['refundRate'] as num).toDouble(),
      transactionTrend: MetricWithTrend.fromMap(map['transactionTrend']),
      totalCoursesListed: map['totalCoursesListed'],
      activeCourses: map['activeCourses'],
      totalBundlesListed: map['totalBundlesListed'],
      activeBundles: map['activeBundles'],
      topSellingCourses: (map['topSellingCourses'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      topSellingBundles: (map['topSellingBundles'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      totalCreators: map['totalCreators'],
      activeCreators: map['activeCreators'],
      topEarningCreators: (map['topEarningCreators'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      topRatedCreators: (map['topRatedCreators'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      revenueByCategory: (map['revenueByCategory'] as List)
          .map((d) => PercentageDistribution.fromMap(d))
          .toList(),
      salesByCategory: (map['salesByCategory'] as List)
          .map((d) => PercentageDistribution.fromMap(d))
          .toList(),
      revenueTimeSeries: (map['revenueTimeSeries'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
      transactionsTimeSeries: (map['transactionsTimeSeries'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
      newListingsTimeSeries: (map['newListingsTimeSeries'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
    );
  }
}

/// User behavior analytics for platform
class PlatformUserAnalytics {
  final AnalyticsDateRange dateRange;
  final DateTime generatedAt;

  // User growth
  final int totalUsers;
  final int newUsers;
  final int activeUsers;
  final int dormantUsers;
  final double userRetentionRate;
  final MetricWithTrend userGrowthTrend;

  // Engagement
  final double averageSessionDuration; // minutes
  final int averageSessionsPerUser;
  final int totalPageViews;
  final double bounceRate;

  // Demographics
  final List<PercentageDistribution> usersByCountry;
  final List<PercentageDistribution> usersByDeviceType;
  final List<ChartData> usersByAgeGroup;

  // Behavior
  final List<TopPerformer> mostSearchedTerms;
  final List<TopPerformer> mostVisitedPages;
  final List<PercentageDistribution> conversionFunnel;

  // Time series
  final List<TimeSeriesDataPoint> dailyActiveUsers;
  final List<TimeSeriesDataPoint> registrationsTimeSeries;

  const PlatformUserAnalytics({
    required this.dateRange,
    required this.generatedAt,
    required this.totalUsers,
    required this.newUsers,
    required this.activeUsers,
    required this.dormantUsers,
    required this.userRetentionRate,
    required this.userGrowthTrend,
    required this.averageSessionDuration,
    required this.averageSessionsPerUser,
    required this.totalPageViews,
    required this.bounceRate,
    required this.usersByCountry,
    required this.usersByDeviceType,
    required this.usersByAgeGroup,
    required this.mostSearchedTerms,
    required this.mostVisitedPages,
    required this.conversionFunnel,
    required this.dailyActiveUsers,
    required this.registrationsTimeSeries,
  });

  Map<String, dynamic> toMap() {
    return {
      'dateRange': dateRange.toMap(),
      'generatedAt': generatedAt.toIso8601String(),
      'totalUsers': totalUsers,
      'newUsers': newUsers,
      'activeUsers': activeUsers,
      'dormantUsers': dormantUsers,
      'userRetentionRate': userRetentionRate,
      'userGrowthTrend': userGrowthTrend.toMap(),
      'averageSessionDuration': averageSessionDuration,
      'averageSessionsPerUser': averageSessionsPerUser,
      'totalPageViews': totalPageViews,
      'bounceRate': bounceRate,
      'usersByCountry': usersByCountry.map((d) => d.toMap()).toList(),
      'usersByDeviceType': usersByDeviceType.map((d) => d.toMap()).toList(),
      'usersByAgeGroup': usersByAgeGroup.map((d) => d.toMap()).toList(),
      'mostSearchedTerms': mostSearchedTerms.map((p) => p.toMap()).toList(),
      'mostVisitedPages': mostVisitedPages.map((p) => p.toMap()).toList(),
      'conversionFunnel': conversionFunnel.map((d) => d.toMap()).toList(),
      'dailyActiveUsers': dailyActiveUsers.map((p) => p.toMap()).toList(),
      'registrationsTimeSeries':
          registrationsTimeSeries.map((p) => p.toMap()).toList(),
    };
  }

  factory PlatformUserAnalytics.fromMap(Map<String, dynamic> map) {
    return PlatformUserAnalytics(
      dateRange: AnalyticsDateRange.fromMap(map['dateRange']),
      generatedAt: DateTime.parse(map['generatedAt']),
      totalUsers: map['totalUsers'],
      newUsers: map['newUsers'],
      activeUsers: map['activeUsers'],
      dormantUsers: map['dormantUsers'],
      userRetentionRate: (map['userRetentionRate'] as num).toDouble(),
      userGrowthTrend: MetricWithTrend.fromMap(map['userGrowthTrend']),
      averageSessionDuration: (map['averageSessionDuration'] as num).toDouble(),
      averageSessionsPerUser: map['averageSessionsPerUser'],
      totalPageViews: map['totalPageViews'],
      bounceRate: (map['bounceRate'] as num).toDouble(),
      usersByCountry: (map['usersByCountry'] as List)
          .map((d) => PercentageDistribution.fromMap(d))
          .toList(),
      usersByDeviceType: (map['usersByDeviceType'] as List)
          .map((d) => PercentageDistribution.fromMap(d))
          .toList(),
      usersByAgeGroup: (map['usersByAgeGroup'] as List)
          .map((d) => ChartData.fromMap(d))
          .toList(),
      mostSearchedTerms: (map['mostSearchedTerms'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      mostVisitedPages: (map['mostVisitedPages'] as List)
          .map((p) => TopPerformer.fromMap(p))
          .toList(),
      conversionFunnel: (map['conversionFunnel'] as List)
          .map((d) => PercentageDistribution.fromMap(d))
          .toList(),
      dailyActiveUsers: (map['dailyActiveUsers'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
      registrationsTimeSeries: (map['registrationsTimeSeries'] as List)
          .map((p) => TimeSeriesDataPoint.fromMap(p))
          .toList(),
    );
  }
}
