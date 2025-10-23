import 'dart:async';
import 'dart:collection';
import 'package:flutter/scheduler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

/// Performance monitoring integration service
/// Handles FPS tracking, memory monitoring, and performance analytics
class PerformanceMonitoringService {
  factory PerformanceMonitoringService() => _instance;
  PerformanceMonitoringService._internal();
  static final PerformanceMonitoringService _instance =
      PerformanceMonitoringService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late SharedPreferences _prefs;

  bool _isInitialized = false;
  bool _isMonitoring = false;

  // FPS tracking
  final Queue<double> _fpsHistory = Queue();
  double _currentFPS = 60.0;
  Timer? _fpsTimer;

  // Performance metrics
  final List<AppPerformanceMetric> _performanceHistory = [];
  final Map<String, RoutePerformance> _routePerformance = {};

  // Screen timing
  final Map<String, DateTime> _screenStartTimes = {};
  final Map<String, Duration> _screenDurations = {};

  // Settings
  bool _trackFPS = true;
  bool _trackRoutePerformance = true;
  bool _uploadMetrics = false;
  int _metricsHistoryLimit = 500;

  /// Initialize performance monitoring service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _prefs = await SharedPreferences.getInstance();

      // Load settings
      await _loadSettings();

      _isInitialized = true;
      Logger.info('Performance monitoring service initialized');
    } catch (e) {
      Logger.error('Error initializing performance monitoring service: $e');
      rethrow;
    }
  }

  /// Load settings
  Future<void> _loadSettings() async {
    try {
      _trackFPS = _prefs.getBool('track_fps') ?? true;
      _trackRoutePerformance =
          _prefs.getBool('track_route_performance') ?? true;
      _uploadMetrics = _prefs.getBool('upload_metrics') ?? false;
      _metricsHistoryLimit = _prefs.getInt('metrics_history_limit') ?? 500;

      Logger.info('Loaded performance monitoring settings');
    } catch (e) {
      Logger.error('Error loading performance monitoring settings: $e');
    }
  }

  /// Start monitoring
  void startMonitoring() {
    if (_isMonitoring) return;

    try {
      _isMonitoring = true;

      if (_trackFPS) {
        _startFPSTracking();
      }

      Logger.info('Performance monitoring started');
    } catch (e) {
      Logger.error('Error starting performance monitoring: $e');
    }
  }

  /// Stop monitoring
  void stopMonitoring() {
    if (!_isMonitoring) return;

    try {
      _isMonitoring = false;
      _fpsTimer?.cancel();

      Logger.info('Performance monitoring stopped');
    } catch (e) {
      Logger.error('Error stopping performance monitoring: $e');
    }
  }

  /// Start FPS tracking
  void _startFPSTracking() {
    _fpsTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _calculateFPS();
    });
  }

  /// Calculate FPS
  void _calculateFPS() {
    try {
      // Using SchedulerBinding to get frame timing
      // This is a simplified implementation - assume 60 FPS when frames are being rendered
      final fps = SchedulerBinding.instance.framesEnabled ? 60.0 : 0.0;

      _currentFPS = fps;
      _fpsHistory.add(fps);

      // Keep only last 60 seconds
      if (_fpsHistory.length > 60) {
        _fpsHistory.removeFirst();
      }

      // Record metric if FPS drops below 50
      if (fps < 50) {
        _recordPerformanceIssue('low_fps', {'fps': fps});
      }
    } catch (e) {
      Logger.error('Error calculating FPS: $e');
    }
  }

  /// Record performance issue
  void _recordPerformanceIssue(String type, Map<String, dynamic> data) {
    try {
      final metric = AppPerformanceMetric(
        timestamp: DateTime.now(),
        type: type,
        data: data,
      );

      _performanceHistory.add(metric);

      // Keep history within limit
      if (_performanceHistory.length > _metricsHistoryLimit) {
        _performanceHistory.removeAt(0);
      }

      Logger.warning('Performance issue: $type - $data');
    } catch (e) {
      Logger.error('Error recording performance issue: $e');
    }
  }

  /// Start route tracking
  void startRouteTracking(String routeName) {
    if (!_trackRoutePerformance) return;

    try {
      _screenStartTimes[routeName] = DateTime.now();
      Logger.info('Started tracking route: $routeName');
    } catch (e) {
      Logger.error('Error starting route tracking: $e');
    }
  }

  /// End route tracking
  void endRouteTracking(String routeName) {
    if (!_trackRoutePerformance) return;

    try {
      final startTime = _screenStartTimes[routeName];
      if (startTime == null) return;

      final duration = DateTime.now().difference(startTime);
      _screenDurations[routeName] = duration;

      // Update route performance stats
      if (_routePerformance.containsKey(routeName)) {
        final perf = _routePerformance[routeName]!;
        perf.addVisit(duration);
      } else {
        _routePerformance[routeName] = RoutePerformance(
          routeName: routeName,
          firstVisit: startTime,
        )..addVisit(duration);
      }

      _screenStartTimes.remove(routeName);

      Logger.info(
          'Route tracking ended: $routeName (duration: ${duration.inSeconds}s)');
    } catch (e) {
      Logger.error('Error ending route tracking: $e');
    }
  }

  /// Record build time
  void recordBuildTime(String widgetName, Duration buildTime) {
    try {
      if (buildTime.inMilliseconds > 16) {
        // Longer than 1 frame at 60fps
        _recordPerformanceIssue('slow_build', {
          'widgetName': widgetName,
          'buildTimeMs': buildTime.inMilliseconds,
        });
      }
    } catch (e) {
      Logger.error('Error recording build time: $e');
    }
  }

  /// Record network request
  void recordNetworkRequest({
    required String endpoint,
    required Duration duration,
    required bool success,
    int? statusCode,
  }) {
    try {
      final metric = AppPerformanceMetric(
        timestamp: DateTime.now(),
        type: 'network_request',
        data: {
          'endpoint': endpoint,
          'durationMs': duration.inMilliseconds,
          'success': success,
          'statusCode': statusCode,
        },
      );

      _performanceHistory.add(metric);

      // Record slow network requests
      if (duration.inSeconds > 3) {
        _recordPerformanceIssue('slow_network', {
          'endpoint': endpoint,
          'durationMs': duration.inMilliseconds,
        });
      }
    } catch (e) {
      Logger.error('Error recording network request: $e');
    }
  }

  /// Get FPS statistics
  Map<String, dynamic> getFPSStatistics() {
    if (_fpsHistory.isEmpty) {
      return {
        'current': 0.0,
        'average': 0.0,
        'min': 0.0,
        'max': 0.0,
      };
    }

    final list = _fpsHistory.toList();
    final avg = list.reduce((a, b) => a + b) / list.length;
    final min = list.reduce((a, b) => a < b ? a : b);
    final max = list.reduce((a, b) => a > b ? a : b);

    return {
      'current': _currentFPS,
      'average': avg,
      'min': min,
      'max': max,
      'samples': list.length,
    };
  }

  /// Get route performance statistics
  Map<String, dynamic> getRoutePerformanceStatistics() {
    final stats = <String, dynamic>{};

    for (final entry in _routePerformance.entries) {
      stats[entry.key] = entry.value.toMap();
    }

    return stats;
  }

  /// Get performance summary
  Map<String, dynamic> getPerformanceSummary() {
    try {
      final fpsStats = getFPSStatistics();

      // Count performance issues by type
      final issuesByType = <String, int>{};
      for (final metric in _performanceHistory) {
        issuesByType[metric.type] = (issuesByType[metric.type] ?? 0) + 1;
      }

      // Get top slow routes
      final sortedRoutes = _routePerformance.entries.toList()
        ..sort((a, b) =>
            b.value.averageDuration.compareTo(a.value.averageDuration));

      final topSlowRoutes = sortedRoutes
          .take(5)
          .map((e) => {
                'route': e.key,
                'avgDurationMs': e.value.averageDuration.inMilliseconds,
                'visits': e.value.visitCount,
              })
          .toList();

      return {
        'fps': fpsStats,
        'totalIssues': _performanceHistory.length,
        'issuesByType': issuesByType,
        'topSlowRoutes': topSlowRoutes,
        'isMonitoring': _isMonitoring,
      };
    } catch (e) {
      Logger.error('Error getting performance summary: $e');
      return {};
    }
  }

  /// Get detailed performance report
  Map<String, dynamic> getDetailedPerformanceReport() {
    try {
      return {
        'summary': getPerformanceSummary(),
        'fpsHistory': _fpsHistory.toList(),
        'routePerformance': getRoutePerformanceStatistics(),
        'recentIssues': _performanceHistory
            .where((m) => DateTime.now().difference(m.timestamp).inMinutes < 30)
            .map((m) => m.toMap())
            .toList(),
      };
    } catch (e) {
      Logger.error('Error getting detailed performance report: $e');
      return {};
    }
  }

  /// Upload metrics to server
  Future<void> uploadMetrics(String userId) async {
    if (!_uploadMetrics) return;

    try {
      final report = getDetailedPerformanceReport();

      await _firestore
          .collection('performance_metrics')
          .doc(userId)
          .collection('reports')
          .add({
        ...report,
        'timestamp': FieldValue.serverTimestamp(),
        'userId': userId,
      });

      Logger.info('Performance metrics uploaded');
    } catch (e) {
      Logger.error('Error uploading metrics: $e');
    }
  }

  /// Clear performance history
  void clearPerformanceHistory() {
    _performanceHistory.clear();
    _fpsHistory.clear();
    _routePerformance.clear();
    _screenDurations.clear();

    Logger.info('Performance history cleared');
  }

  /// Enable FPS tracking
  Future<void> enableFPSTracking(bool enable) async {
    try {
      _trackFPS = enable;
      await _prefs.setBool('track_fps', enable);

      if (enable && _isMonitoring) {
        _startFPSTracking();
      } else {
        _fpsTimer?.cancel();
      }

      Logger.info('FPS tracking ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling FPS tracking: $e');
    }
  }

  /// Enable route performance tracking
  Future<void> enableRoutePerformanceTracking(bool enable) async {
    try {
      _trackRoutePerformance = enable;
      await _prefs.setBool('track_route_performance', enable);

      Logger.info(
          'Route performance tracking ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling route performance tracking: $e');
    }
  }

  /// Enable metrics upload
  Future<void> enableMetricsUpload(bool enable) async {
    try {
      _uploadMetrics = enable;
      await _prefs.setBool('upload_metrics', enable);

      Logger.info('Metrics upload ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling metrics upload: $e');
    }
  }

  /// Get monitoring settings
  Map<String, bool> getMonitoringSettings() {
    return {
      'trackFPS': _trackFPS,
      'trackRoutePerformance': _trackRoutePerformance,
      'uploadMetrics': _uploadMetrics,
      'isMonitoring': _isMonitoring,
    };
  }

  /// Dispose
  void dispose() {
    _fpsTimer?.cancel();
  }
}

/// App performance metric model
class AppPerformanceMetric {
  final DateTime timestamp;
  final String type;
  final Map<String, dynamic> data;

  AppPerformanceMetric({
    required this.timestamp,
    required this.type,
    required this.data,
  });

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'type': type,
      'data': data,
    };
  }
}

/// Route performance model
class RoutePerformance {
  final String routeName;
  final DateTime firstVisit;
  final List<Duration> durations = [];

  RoutePerformance({
    required this.routeName,
    required this.firstVisit,
  });

  void addVisit(Duration duration) {
    durations.add(duration);

    // Keep only last 100 visits
    if (durations.length > 100) {
      durations.removeAt(0);
    }
  }

  int get visitCount => durations.length;

  Duration get averageDuration {
    if (durations.isEmpty) return Duration.zero;

    final total = durations.fold<int>(
      0,
      (total, d) => total + d.inMilliseconds,
    );

    return Duration(milliseconds: total ~/ durations.length);
  }

  Duration get minDuration {
    if (durations.isEmpty) return Duration.zero;
    return durations.reduce((a, b) => a < b ? a : b);
  }

  Duration get maxDuration {
    if (durations.isEmpty) return Duration.zero;
    return durations.reduce((a, b) => a > b ? a : b);
  }

  Map<String, dynamic> toMap() {
    return {
      'routeName': routeName,
      'visitCount': visitCount,
      'avgDurationMs': averageDuration.inMilliseconds,
      'minDurationMs': minDuration.inMilliseconds,
      'maxDurationMs': maxDuration.inMilliseconds,
      'firstVisit': firstVisit.toIso8601String(),
    };
  }
}
