// Marketplace Analytics Service
// Core backend service for fetching and calculating analytics data

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/analytics/analytics_models.dart';
import '../../models/analytics/marketplace_analytics_models.dart';

class MarketplaceAnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================================
  // CREATOR REVENUE ANALYTICS
  // ============================================================================

  /// Get comprehensive revenue analytics for a creator
  Future<CreatorRevenueAnalytics> getCreatorRevenueAnalytics({
    required String creatorId,
    required AnalyticsDateRange dateRange,
  }) async {
    try {
      // Fetch all transactions for this creator in date range
      final transactionsQuery = await _firestore
          .collection('transactions')
          .where('creatorId', isEqualTo: creatorId)
          .where('createdAt', isGreaterThanOrEqualTo: dateRange.start)
          .where('createdAt', isLessThanOrEqualTo: dateRange.end)
          .where('status', isEqualTo: 'completed')
          .get();

      // Calculate current period metrics
      double totalRevenue = 0;
      double courseRevenue = 0;
      double bundleRevenue = 0;
      double tipRevenue = 0;
      int totalTransactions = transactionsQuery.docs.length;

      final revenueByProduct = <String, double>{};
      final revenueByCategory = <String, double>{};
      final revenueByDate = <DateTime, double>{};

      for (final doc in transactionsQuery.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final type = data['type'] as String?;
        final productId = data['productId'] as String?;
        final category = data['category'] as String?;
        final createdAt =
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

        totalRevenue += amount;

        // Categorize by type
        if (type == 'course_purchase') {
          courseRevenue += amount;
        } else if (type == 'bundle_purchase') {
          bundleRevenue += amount;
        } else if (type == 'tip') {
          tipRevenue += amount;
        }

        // Track by product
        if (productId != null) {
          revenueByProduct[productId] =
              (revenueByProduct[productId] ?? 0) + amount;
        }

        // Track by category
        if (category != null) {
          revenueByCategory[category] =
              (revenueByCategory[category] ?? 0) + amount;
        }

        // Track by date (daily)
        final dateKey =
            DateTime(createdAt.year, createdAt.month, createdAt.day);
        revenueByDate[dateKey] = (revenueByDate[dateKey] ?? 0) + amount;
      }

      // Calculate previous period metrics for comparison
      final previousDateRange = _getPreviousPeriod(dateRange);
      final previousTransactionsQuery = await _firestore
          .collection('transactions')
          .where('creatorId', isEqualTo: creatorId)
          .where('createdAt', isGreaterThanOrEqualTo: previousDateRange.start)
          .where('createdAt', isLessThanOrEqualTo: previousDateRange.end)
          .where('status', isEqualTo: 'completed')
          .get();

      double previousPeriodRevenue = 0;
      int previousTransactions = previousTransactionsQuery.docs.length;

      for (final doc in previousTransactionsQuery.docs) {
        final amount = (doc.data()['amount'] as num?)?.toDouble() ?? 0.0;
        previousPeriodRevenue += amount;
      }

      // Calculate averages
      final averageOrderValue =
          totalTransactions > 0 ? totalRevenue / totalTransactions : 0.0;
      final previousAOV = previousTransactions > 0
          ? previousPeriodRevenue / previousTransactions
          : 0.0;

      // Build time series (daily revenue)
      final revenueTimeSeries = revenueByDate.entries
          .map((e) => TimeSeriesDataPoint(timestamp: e.key, value: e.value))
          .toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      // Get top courses and bundles
      final topCourses = await _getTopPerformingProducts(
        creatorId: creatorId,
        productType: 'course',
        metric: 'revenue',
        dateRange: dateRange,
        limit: 5,
      );

      final topBundles = await _getTopPerformingProducts(
        creatorId: creatorId,
        productType: 'bundle',
        metric: 'revenue',
        dateRange: dateRange,
        limit: 5,
      );

      // Calculate revenue by category percentages
      final totalCategoryRevenue =
          revenueByCategory.values.fold(0.0, (a, b) => a + b);
      final revenueByCategDistribution = revenueByCategory.entries
          .map((e) => PercentageDistribution(
                category: e.key,
                percentage: totalCategoryRevenue > 0
                    ? (e.value / totalCategoryRevenue) * 100
                    : 0,
                value: e.value,
                count: 0, // We'd need to query count separately
              ))
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      // Create trend metrics
      final revenueTrend = MetricWithTrend(
        name: 'Revenue',
        currentValue: totalRevenue,
        previousValue: previousPeriodRevenue,
        unit: '\$',
      );

      final transactionTrend = MetricWithTrend(
        name: 'Transactions',
        currentValue: totalTransactions.toDouble(),
        previousValue: previousTransactions.toDouble(),
        unit: 'sales',
      );

      final aovTrend = MetricWithTrend(
        name: 'Average Order Value',
        currentValue: averageOrderValue,
        previousValue: previousAOV,
        unit: '\$',
      );

      return CreatorRevenueAnalytics(
        creatorId: creatorId,
        dateRange: dateRange,
        generatedAt: DateTime.now(),
        totalRevenue: totalRevenue,
        courseRevenue: courseRevenue,
        bundleRevenue: bundleRevenue,
        tipRevenue: tipRevenue,
        previousPeriodRevenue: previousPeriodRevenue,
        totalTransactions: totalTransactions,
        averageOrderValue: averageOrderValue,
        revenueTimeSeries: revenueTimeSeries,
        topCourses: topCourses,
        topBundles: topBundles,
        revenueByCategory: revenueByCategDistribution,
        revenueTrend: revenueTrend,
        transactionTrend: transactionTrend,
        aovTrend: aovTrend,
      );
    } catch (e) {
      print('Error fetching creator revenue analytics: $e');
      rethrow;
    }
  }

  // ============================================================================
  // CREATOR ENGAGEMENT ANALYTICS
  // ============================================================================

  /// Get comprehensive engagement analytics for a creator
  Future<CreatorEngagementAnalytics> getCreatorEngagementAnalytics({
    required String creatorId,
    required AnalyticsDateRange dateRange,
  }) async {
    try {
      // Fetch creator's courses
      final coursesQuery = await _firestore
          .collection('courses')
          .where('creatorId', isEqualTo: creatorId)
          .get();

      final courseIds = coursesQuery.docs.map((doc) => doc.id).toList();

      if (courseIds.isEmpty) {
        return _getEmptyEngagementAnalytics(creatorId, dateRange);
      }

      // Fetch enrollments in date range
      final enrollmentsQuery = await _firestore
          .collectionGroup('enrollments')
          .where('courseId',
              whereIn: courseIds.take(10).toList()) // Firestore limit
          .where('enrolledAt', isGreaterThanOrEqualTo: dateRange.start)
          .where('enrolledAt', isLessThanOrEqualTo: dateRange.end)
          .get();

      // Calculate engagement metrics
      final uniqueStudents = <String>{};
      int totalCourseViews = 0;
      int totalCompletions = 0;
      final completionRates = <double>[];
      final enrollmentsByDate = <DateTime, int>{};

      for (final doc in enrollmentsQuery.docs) {
        final data = doc.data();
        final studentId = data['userId'] as String?;
        final progress = (data['progress'] as num?)?.toDouble() ?? 0.0;
        final enrolledAt =
            (data['enrolledAt'] as Timestamp?)?.toDate() ?? DateTime.now();

        if (studentId != null) {
          uniqueStudents.add(studentId);
        }

        totalCourseViews++;

        if (progress >= 100.0) {
          totalCompletions++;
        }

        completionRates.add(progress);

        // Track enrollments by date
        final dateKey =
            DateTime(enrolledAt.year, enrolledAt.month, enrolledAt.day);
        enrollmentsByDate[dateKey] = (enrollmentsByDate[dateKey] ?? 0) + 1;
      }

      final totalStudents = uniqueStudents.length;
      final averageCompletionRate = completionRates.isEmpty
          ? 0.0
          : completionRates.reduce((a, b) => a + b) / completionRates.length;

      // Fetch reviews
      final reviewsQuery = await _firestore
          .collectionGroup('reviews')
          .where('creatorId', isEqualTo: creatorId)
          .where('createdAt', isGreaterThanOrEqualTo: dateRange.start)
          .where('createdAt', isLessThanOrEqualTo: dateRange.end)
          .get();

      int totalReviews = reviewsQuery.docs.length;
      double sumRatings = 0;

      for (final doc in reviewsQuery.docs) {
        final rating = (doc.data()['rating'] as num?)?.toDouble() ?? 0.0;
        sumRatings += rating;
      }

      final averageRating = totalReviews > 0 ? sumRatings / totalReviews : 0.0;

      // Build time series
      final viewsTimeSeries = <TimeSeriesDataPoint>[];
      final enrollmentsTimeSeries = enrollmentsByDate.entries
          .map((e) =>
              TimeSeriesDataPoint(timestamp: e.key, value: e.value.toDouble()))
          .toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      // Get previous period for trends
      final previousDateRange = _getPreviousPeriod(dateRange);
      final previousEnrollmentsQuery = await _firestore
          .collectionGroup('enrollments')
          .where('courseId', whereIn: courseIds.take(10).toList())
          .where('enrolledAt', isGreaterThanOrEqualTo: previousDateRange.start)
          .where('enrolledAt', isLessThanOrEqualTo: previousDateRange.end)
          .get();

      final previousStudents = <String>{};
      for (final doc in previousEnrollmentsQuery.docs) {
        final studentId = doc.data()['userId'] as String?;
        if (studentId != null) {
          previousStudents.add(studentId);
        }
      }

      // Get top performing courses
      final mostViewedCourses = await _getTopPerformingProducts(
        creatorId: creatorId,
        productType: 'course',
        metric: 'views',
        dateRange: dateRange,
        limit: 5,
      );

      final highestRatedCourses = await _getTopPerformingProducts(
        creatorId: creatorId,
        productType: 'course',
        metric: 'rating',
        dateRange: dateRange,
        limit: 5,
      );

      final mostCompletedCourses = await _getTopPerformingProducts(
        creatorId: creatorId,
        productType: 'course',
        metric: 'completions',
        dateRange: dateRange,
        limit: 5,
      );

      // Create trend metrics
      final studentsTrend = MetricWithTrend(
        name: 'Students',
        currentValue: totalStudents.toDouble(),
        previousValue: previousStudents.length.toDouble(),
        unit: 'students',
      );

      final engagementTrend = MetricWithTrend(
        name: 'Course Views',
        currentValue: totalCourseViews.toDouble(),
        previousValue: previousEnrollmentsQuery.docs.length.toDouble(),
        unit: 'views',
      );

      final ratingTrend = MetricWithTrend(
        name: 'Rating',
        currentValue: averageRating,
        previousValue: averageRating, // Would need separate previous query
        unit: '★',
      );

      return CreatorEngagementAnalytics(
        creatorId: creatorId,
        dateRange: dateRange,
        generatedAt: DateTime.now(),
        totalStudents: totalStudents,
        newStudents: totalStudents, // Would need better tracking
        activeStudents: totalStudents,
        studentRetentionRate: 0.0, // Would need historical data
        totalCourseViews: totalCourseViews,
        totalCompletions: totalCompletions,
        averageCompletionRate: averageCompletionRate,
        totalReviews: totalReviews,
        averageRating: averageRating,
        totalQuestions: 0, // Would need separate query
        totalComments: 0, // Would need separate query
        responseRate: 0.0, // Would need separate tracking
        averageResponseTime: 0.0, // Would need separate tracking
        mostViewedCourses: mostViewedCourses,
        highestRatedCourses: highestRatedCourses,
        mostCompletedCourses: mostCompletedCourses,
        studentsTrend: studentsTrend,
        engagementTrend: engagementTrend,
        ratingTrend: ratingTrend,
        viewsTimeSeries: viewsTimeSeries,
        enrollmentsTimeSeries: enrollmentsTimeSeries,
      );
    } catch (e) {
      print('Error fetching creator engagement analytics: $e');
      rethrow;
    }
  }

  // ============================================================================
  // PLATFORM ANALYTICS
  // ============================================================================

  /// Get platform-wide marketplace analytics
  Future<PlatformMarketplaceAnalytics> getPlatformMarketplaceAnalytics({
    required AnalyticsDateRange dateRange,
  }) async {
    try {
      // Fetch all transactions in date range
      final transactionsQuery = await _firestore
          .collection('transactions')
          .where('createdAt', isGreaterThanOrEqualTo: dateRange.start)
          .where('createdAt', isLessThanOrEqualTo: dateRange.end)
          .where('status', isEqualTo: 'completed')
          .get();

      double totalGrossRevenue = 0;
      double platformFees = 0;
      double processingFees = 0;
      int totalTransactions = transactionsQuery.docs.length;
      int refundCount = 0;
      final revenueByDate = <DateTime, double>{};
      final transactionsByDate = <DateTime, int>{};

      for (final doc in transactionsQuery.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final platformFee = (data['platformFee'] as num?)?.toDouble() ?? 0.0;
        final processingFee =
            (data['processingFee'] as num?)?.toDouble() ?? 0.0;
        final isRefund = data['isRefund'] as bool? ?? false;
        final createdAt =
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

        totalGrossRevenue += amount;
        platformFees += platformFee;
        processingFees += processingFee;

        if (isRefund) refundCount++;

        final dateKey =
            DateTime(createdAt.year, createdAt.month, createdAt.day);
        revenueByDate[dateKey] = (revenueByDate[dateKey] ?? 0) + amount;
        transactionsByDate[dateKey] = (transactionsByDate[dateKey] ?? 0) + 1;
      }

      final totalNetRevenue = totalGrossRevenue - platformFees - processingFees;
      final averageTransactionValue =
          totalTransactions > 0 ? totalGrossRevenue / totalTransactions : 0.0;
      final refundRate =
          totalTransactions > 0 ? (refundCount / totalTransactions) * 100 : 0.0;

      // Get previous period
      final previousDateRange = _getPreviousPeriod(dateRange);
      final previousTransactionsQuery = await _firestore
          .collection('transactions')
          .where('createdAt', isGreaterThanOrEqualTo: previousDateRange.start)
          .where('createdAt', isLessThanOrEqualTo: previousDateRange.end)
          .where('status', isEqualTo: 'completed')
          .get();

      double previousRevenue = 0;
      for (final doc in previousTransactionsQuery.docs) {
        previousRevenue += (doc.data()['amount'] as num?)?.toDouble() ?? 0.0;
      }

      // Build time series
      final revenueTimeSeries = revenueByDate.entries
          .map((e) => TimeSeriesDataPoint(timestamp: e.key, value: e.value))
          .toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      final transactionsTimeSeries = transactionsByDate.entries
          .map((e) =>
              TimeSeriesDataPoint(timestamp: e.key, value: e.value.toDouble()))
          .toList()
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

      // Product metrics
      final coursesQuery = await _firestore.collection('courses').get();
      final bundlesQuery = await _firestore.collection('bundles').get();

      final totalCoursesListed = coursesQuery.docs.length;
      final activeCourses = coursesQuery.docs
          .where((doc) => doc.data()['status'] == 'active')
          .length;
      final totalBundlesListed = bundlesQuery.docs.length;
      final activeBundles = bundlesQuery.docs
          .where((doc) => doc.data()['status'] == 'active')
          .length;

      // Creator metrics
      final creatorsQuery = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'creator')
          .get();

      final totalCreators = creatorsQuery.docs.length;
      final activeCreators = 0; // Would need activity tracking

      // Top performers (simplified - would need more sophisticated queries)
      final topSellingCourses = <TopPerformer>[];
      final topSellingBundles = <TopPerformer>[];
      final topEarningCreators = <TopPerformer>[];
      final topRatedCreators = <TopPerformer>[];

      // Category distribution (placeholder)
      final revenueByCategory = <PercentageDistribution>[];
      final salesByCategory = <PercentageDistribution>[];

      // New listings time series (placeholder)
      final newListingsTimeSeries = <TimeSeriesDataPoint>[];

      // Create trends
      final revenueTrend = MetricWithTrend(
        name: 'Revenue',
        currentValue: totalGrossRevenue,
        previousValue: previousRevenue,
        unit: '\$',
      );

      final transactionTrend = MetricWithTrend(
        name: 'Transactions',
        currentValue: totalTransactions.toDouble(),
        previousValue: previousTransactionsQuery.docs.length.toDouble(),
        unit: 'transactions',
      );

      return PlatformMarketplaceAnalytics(
        dateRange: dateRange,
        generatedAt: DateTime.now(),
        totalGrossRevenue: totalGrossRevenue,
        totalNetRevenue: totalNetRevenue,
        platformFees: platformFees,
        processingFees: processingFees,
        revenueTrend: revenueTrend,
        totalTransactions: totalTransactions,
        averageTransactionValue: averageTransactionValue,
        refundCount: refundCount,
        refundRate: refundRate,
        transactionTrend: transactionTrend,
        totalCoursesListed: totalCoursesListed,
        activeCourses: activeCourses,
        totalBundlesListed: totalBundlesListed,
        activeBundles: activeBundles,
        topSellingCourses: topSellingCourses,
        topSellingBundles: topSellingBundles,
        totalCreators: totalCreators,
        activeCreators: activeCreators,
        topEarningCreators: topEarningCreators,
        topRatedCreators: topRatedCreators,
        revenueByCategory: revenueByCategory,
        salesByCategory: salesByCategory,
        revenueTimeSeries: revenueTimeSeries,
        transactionsTimeSeries: transactionsTimeSeries,
        newListingsTimeSeries: newListingsTimeSeries,
      );
    } catch (e) {
      print('Error fetching platform marketplace analytics: $e');
      rethrow;
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Get top performing products by metric
  Future<List<TopPerformer>> _getTopPerformingProducts({
    required String creatorId,
    required String productType,
    required String metric,
    required AnalyticsDateRange dateRange,
    int limit = 5,
  }) async {
    try {
      // This is a simplified version - would need more sophisticated aggregation
      final collection = productType == 'course' ? 'courses' : 'bundles';
      final productsQuery = await _firestore
          .collection(collection)
          .where('creatorId', isEqualTo: creatorId)
          .limit(limit)
          .get();

      final performers = <TopPerformer>[];
      int rank = 1;

      for (final doc in productsQuery.docs) {
        final data = doc.data();
        performers.add(TopPerformer(
          id: doc.id,
          title: data['title'] as String? ?? 'Untitled',
          imageUrl: data['thumbnailUrl'] as String?,
          value: 0.0, // Would calculate from transactions
          metric: metric,
          rank: rank++,
          details: {'type': productType},
        ));
      }

      return performers;
    } catch (e) {
      print('Error fetching top performing products: $e');
      return [];
    }
  }

  /// Calculate previous period date range
  AnalyticsDateRange _getPreviousPeriod(AnalyticsDateRange current) {
    final duration = current.end.difference(current.start);
    final previousEnd = current.start.subtract(const Duration(seconds: 1));
    final previousStart = previousEnd.subtract(duration);
    return AnalyticsDateRange(start: previousStart, end: previousEnd);
  }

  /// Get empty engagement analytics (fallback)
  CreatorEngagementAnalytics _getEmptyEngagementAnalytics(
    String creatorId,
    AnalyticsDateRange dateRange,
  ) {
    final emptyTrend = MetricWithTrend(
      name: 'Empty',
      currentValue: 0,
      previousValue: 0,
      unit: '',
    );

    return CreatorEngagementAnalytics(
      creatorId: creatorId,
      dateRange: dateRange,
      generatedAt: DateTime.now(),
      totalStudents: 0,
      newStudents: 0,
      activeStudents: 0,
      studentRetentionRate: 0,
      totalCourseViews: 0,
      totalCompletions: 0,
      averageCompletionRate: 0,
      totalReviews: 0,
      averageRating: 0,
      totalQuestions: 0,
      totalComments: 0,
      responseRate: 0,
      averageResponseTime: 0,
      mostViewedCourses: [],
      highestRatedCourses: [],
      mostCompletedCourses: [],
      studentsTrend: emptyTrend,
      engagementTrend: emptyTrend,
      ratingTrend: emptyTrend,
      viewsTimeSeries: [],
      enrollmentsTimeSeries: [],
    );
  }

  // ============================================================================
  // CHART DATA HELPERS - For real-time data visualization
  // ============================================================================

  /// Get revenue breakdown by source (courses, bundles, tips)
  /// Used for pie chart visualization
  Future<Map<String, double>> getRevenueBreakdownBySource({
    required String creatorId,
    required AnalyticsDateRange dateRange,
  }) async {
    try {
      final transactionsQuery = await _firestore
          .collection('transactions')
          .where('creatorId', isEqualTo: creatorId)
          .where('createdAt', isGreaterThanOrEqualTo: dateRange.start)
          .where('createdAt', isLessThanOrEqualTo: dateRange.end)
          .where('status', isEqualTo: 'completed')
          .get();

      double courseRevenue = 0;
      double bundleRevenue = 0;
      double tipRevenue = 0;

      for (final doc in transactionsQuery.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final type = data['type'] as String?;

        if (type == 'course_purchase') {
          courseRevenue += amount;
        } else if (type == 'bundle_purchase') {
          bundleRevenue += amount;
        } else if (type == 'tip') {
          tipRevenue += amount;
        }
      }

      return {
        'courses': courseRevenue,
        'bundles': bundleRevenue,
        'tips': tipRevenue,
      };
    } catch (e) {
      print('Error fetching revenue breakdown: $e');
      return {'courses': 0, 'bundles': 0, 'tips': 0};
    }
  }

  /// Get daily enrollment counts for time series visualization
  /// Returns map of date to enrollment count
  Future<Map<DateTime, int>> getEnrollmentsByDate({
    required String creatorId,
    required AnalyticsDateRange dateRange,
  }) async {
    try {
      final enrollmentsQuery = await _firestore
          .collection('enrollments')
          .where('creatorId', isEqualTo: creatorId)
          .where('enrolledAt', isGreaterThanOrEqualTo: dateRange.start)
          .where('enrolledAt', isLessThanOrEqualTo: dateRange.end)
          .get();

      final enrollmentsByDate = <DateTime, int>{};

      for (final doc in enrollmentsQuery.docs) {
        final data = doc.data();
        final enrolledAt =
            (data['enrolledAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        final dateKey =
            DateTime(enrolledAt.year, enrolledAt.month, enrolledAt.day);

        enrollmentsByDate[dateKey] = (enrollmentsByDate[dateKey] ?? 0) + 1;
      }

      return enrollmentsByDate;
    } catch (e) {
      print('Error fetching enrollments by date: $e');
      return {};
    }
  }

  /// Get rating distribution (1-5 stars) for rating chart
  /// Returns map of rating value to count
  Future<Map<int, int>> getRatingDistribution({
    required String creatorId,
  }) async {
    try {
      final reviewsQuery = await _firestore
          .collection('reviews')
          .where('creatorId', isEqualTo: creatorId)
          .get();

      final ratingCounts = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};

      for (final doc in reviewsQuery.docs) {
        final data = doc.data();
        final rating = (data['rating'] as num?)?.toInt() ?? 0;

        if (rating >= 1 && rating <= 5) {
          ratingCounts[rating] = (ratingCounts[rating] ?? 0) + 1;
        }
      }

      return ratingCounts;
    } catch (e) {
      print('Error fetching rating distribution: $e');
      return {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    }
  }

  /// Get daily revenue for revenue trend chart
  /// Returns map of date to revenue amount
  Future<Map<DateTime, double>> getDailyRevenue({
    required String creatorId,
    required AnalyticsDateRange dateRange,
  }) async {
    try {
      final transactionsQuery = await _firestore
          .collection('transactions')
          .where('creatorId', isEqualTo: creatorId)
          .where('createdAt', isGreaterThanOrEqualTo: dateRange.start)
          .where('createdAt', isLessThanOrEqualTo: dateRange.end)
          .where('status', isEqualTo: 'completed')
          .get();

      final revenueByDate = <DateTime, double>{};

      for (final doc in transactionsQuery.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final createdAt =
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        final dateKey =
            DateTime(createdAt.year, createdAt.month, createdAt.day);

        revenueByDate[dateKey] = (revenueByDate[dateKey] ?? 0) + amount;
      }

      return revenueByDate;
    } catch (e) {
      print('Error fetching daily revenue: $e');
      return {};
    }
  }

  /// Get enrollments for the previous period (for comparison)
  /// Previous period is the same duration as the current period, but shifted back
  Future<Map<DateTime, int>> getPreviousPeriodEnrollments({
    required String creatorId,
    required AnalyticsDateRange currentPeriod,
  }) async {
    try {
      // Calculate previous period with same duration
      final durationDays =
          currentPeriod.end.difference(currentPeriod.start).inDays;
      final previousStart =
          currentPeriod.start.subtract(Duration(days: durationDays));
      final previousEnd = currentPeriod.start.subtract(const Duration(days: 1));

      final previousPeriod = AnalyticsDateRange(
        start: previousStart,
        end: previousEnd,
      );

      // Get enrollments for previous period
      final enrollmentsQuery = await _firestore
          .collection('enrollments')
          .where('creatorId', isEqualTo: creatorId)
          .where('enrolledAt', isGreaterThanOrEqualTo: previousPeriod.start)
          .where('enrolledAt', isLessThanOrEqualTo: previousPeriod.end)
          .get();

      final enrollmentsByDate = <DateTime, int>{};

      for (final doc in enrollmentsQuery.docs) {
        final data = doc.data();
        final enrolledAt =
            (data['enrolledAt'] as Timestamp?)?.toDate() ?? DateTime.now();

        // Shift the date to align with current period for comparison
        final daysSinceStart =
            enrolledAt.difference(previousPeriod.start).inDays;
        final alignedDate =
            currentPeriod.start.add(Duration(days: daysSinceStart));
        final dateKey =
            DateTime(alignedDate.year, alignedDate.month, alignedDate.day);

        enrollmentsByDate[dateKey] = (enrollmentsByDate[dateKey] ?? 0) + 1;
      }

      return enrollmentsByDate;
    } catch (e) {
      print('Error fetching previous period enrollments: $e');
      return {};
    }
  }
}
