import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../services/integration_service.dart';
import '../core/result/result.dart';
import '../core/cache/enhanced_cache_service.dart';

/// Analytics provider for managing performance data and insights
class AnalyticsProvider extends ChangeNotifier {
  AnalyticsProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;
  final EnhancedCacheService _cache = EnhancedCacheService.instance;

  Map<String, dynamic>? _performanceData;
  List<Map<String, dynamic>> _aiRecommendations = [];
  bool _isLoading = false;
  String? _error;

  // Cache TTL (5 minutes for analytics data)
  static const Duration _analyticsCacheTTL = Duration(minutes: 5);

  // Getters
  Map<String, dynamic>? get performanceData => _performanceData;
  List<Map<String, dynamic>> get aiRecommendations => _aiRecommendations;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get analytics =>
      _performanceData; // Alias for UI compatibility

  /// Load analytics data (alias for loadPerformanceData)
  Future<void> loadAnalytics(String userId) async {
    await loadPerformanceData(userId: userId);
  }

  /// Load performance data
  Future<void> loadPerformanceData({String? userId}) async {
    _setLoading(true);
    try {
      // Check cache first
      final cacheKey = 'performance_data_${userId ?? 'default'}';
      final cached = await _cache.get<Map<String, dynamic>>(cacheKey);

      if (cached != null) {
        _performanceData = cached;
        _error = null;
        _setLoading(false);
        return;
      }

      // Cache miss - fetch from API
      final result = await _integrationService.getPerformanceData();
      if (result.isSuccess) {
        _performanceData = result.data;
        _error = null;

        // Cache the result
        await _cache.set(
          cacheKey,
          _performanceData!,
          duration: _analyticsCacheTTL,
        );
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Get summary stats
  Map<String, dynamic> getSummaryStats() {
    return _performanceData ?? {};
  }

  /// Get insights
  List<Map<String, dynamic>> getInsights() {
    return _aiRecommendations;
  }

  /// Get goals progress
  Map<String, dynamic> get goalsProgress =>
      _performanceData?['goalsProgress'] ?? {};

  /// Get selected time range
  String get selectedTimeRange =>
      _performanceData?['selectedTimeRange'] ?? '7d';

  /// Set selected time range
  void setSelectedTimeRange(String range) {
    if (_performanceData != null) {
      _performanceData!['selectedTimeRange'] = range;
      notifyListeners();
    }
  }

  /// Get chart data (as list of points with label/value)
  List<Map<String, dynamic>> getChartData(String chartType) {
    final data = _performanceData?['charts']?[chartType];
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    return const [];
  }

  /// Get learning pattern data
  Map<String, dynamic> getLearningPatternData() {
    return _performanceData?['learningPatterns'] ?? {};
  }

  /// Get peak study hours for performance-based scheduling
  /// Returns a map of hour -> performance score (0-1)
  Map<int, double> getPeakStudyHours() {
    final patternData = getLearningPatternData();
    final hourlyPattern = patternData['hourlyPattern'] as List?;

    if (hourlyPattern == null || hourlyPattern.isEmpty) {
      return {};
    }

    // Find max value for normalization
    final maxValue = hourlyPattern.reduce((a, b) => a > b ? a : b).toDouble();

    if (maxValue == 0) return {};

    // Create normalized performance map
    final peakHours = <int, double>{};
    for (int i = 0; i < hourlyPattern.length; i++) {
      final value = (hourlyPattern[i] ?? 0).toDouble();
      peakHours[i] = value / maxValue; // Normalize to 0-1
    }

    return peakHours;
  }

  /// Get top N peak hours sorted by performance
  List<int> getTopPeakHours({int count = 3}) {
    final peakHours = getPeakStudyHours();

    if (peakHours.isEmpty) {
      // Default peak hours if no data: 9am, 2pm, 7pm
      return [9, 14, 19];
    }

    final sorted = peakHours.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(count).map((e) => e.key).toList();
  }

  /// Get subject performance data
  Map<String, dynamic> getSubjectPerformanceData(String subject) {
    return _performanceData?['subjects']?[subject] ?? {};
  }

  /// Get performance distribution data
  Map<String, dynamic> getPerformanceDistributionData() {
    return _performanceData?['distribution'] ?? {};
  }

  /// Get streak analytics
  Map<String, dynamic> get streakAnalytics =>
      _performanceData?['streaks'] ?? {};

  /// Get performance analytics
  Map<String, dynamic> get performanceAnalytics =>
      _performanceData?['performance'] ?? {};

  /// Get comparative analytics
  Map<String, dynamic> get comparativeAnalytics =>
      _performanceData?['comparative'] ?? {};

  /// Get learning insights
  List<Map<String, dynamic>> getLearningInsights() {
    return _aiRecommendations;
  }

  /// Get performance insights data
  Map<String, dynamic> getPerformanceInsightsData() {
    return _performanceData?['performanceInsights'] ?? {};
  }

  /// Get recommendations
  List<Map<String, dynamic>> getRecommendations() {
    return _aiRecommendations;
  }

  /// Get goal progress
  Map<String, dynamic> getGoalProgress() {
    return _performanceData?['goalProgress'] ?? {};
  }

  /// Get overview data (alias for performanceData)
  Map<String, dynamic>? get overviewData => _performanceData;

  /// Get study habits data
  Map<String, dynamic> get studyHabits =>
      _performanceData?['studyHabits'] ?? {};

  /// Get achievements data
  Map<String, dynamic> get achievements =>
      _performanceData?['achievements'] ?? {};

  /// Get study time data
  List<dynamic> get studyTimeData => _performanceData?['studyTimeData'] ?? [];

  /// Get weak areas data
  List<dynamic> get weakAreas => _performanceData?['weakAreas'] ?? [];

  /// Get improvement trends data
  List<dynamic> get improvementTrends =>
      _performanceData?['improvementTrends'] ?? [];

  /// Get recommendations (alias for aiRecommendations)
  List<Map<String, dynamic>> get recommendations => _aiRecommendations;

  /// Get goal progress (alias for getGoalProgress)
  Map<String, dynamic> get goalProgress => getGoalProgress();

  /// Load AI recommendations
  Future<void> loadAIRecommendations() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getAIRecommendations();
      if (result.isSuccess) {
        _aiRecommendations = result.data ?? [];
        _error = null;
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Get performance insights
  Future<Result<Map<String, dynamic>>> getPerformanceInsights() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getPerformanceInsights();
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Export performance data
  Future<Result<String>> exportPerformanceData() async {
    _setLoading(true);
    try {
      final result = await _integrationService.exportPerformanceData();
      if (result.isError) {
        return Result.error(result.errorMessage!);
      }
      // Convert map to JSON string
      final jsonString = jsonEncode(result.data);
      return Result.success(jsonString);
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    // Use PostFrameCallback to prevent setState during build
    SchedulerBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }
}
