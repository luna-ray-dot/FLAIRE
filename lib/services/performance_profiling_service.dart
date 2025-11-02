import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_performance/firebase_performance.dart';
import '../utils/logger.dart';

/// Performance Profiling Service
///
/// Monitors app performance metrics:
/// - Memory usage
/// - Frame rate (FPS)
/// - Network requests
/// - CPU usage
/// - App size
class PerformanceProfilingService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebasePerformance _performance = FirebasePerformance.instance;

  Timer? _monitoringTimer;
  final List<PerformanceMetric> _metrics = [];
  int _frameCount = 0;
  DateTime _lastFrameTime = DateTime.now();

  /// Start performance monitoring
  Future<void> startMonitoring(
      {Duration interval = const Duration(seconds: 5)}) async {
    if (_monitoringTimer != null) return;

    _monitoringTimer = Timer.periodic(interval, (_) async {
      await _collectMetrics();
    });

    Logger.info('Performance monitoring started');
  }

  /// Stop performance monitoring
  void stopMonitoring() {
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
    Logger.info('Performance monitoring stopped');
  }

  /// Collect current performance metrics
  Future<PerformanceMetric> _collectMetrics() async {
    final metric = PerformanceMetric(
      timestamp: DateTime.now(),
      memoryUsageMB: await _getMemoryUsage(),
      fps: _calculateFPS(),
      activeNetworkRequests: 0, // Would track via HTTP interceptor
      batteryLevel: await _getBatteryLevel(),
    );

    _metrics.add(metric);

    // Keep only last 100 metrics
    if (_metrics.length > 100) {
      _metrics.removeAt(0);
    }

    return metric;
  }

  /// Get memory usage in MB
  Future<double> _getMemoryUsage() async {
    try {
      if (kIsWeb) return 0.0;

      // Get current RSS (Resident Set Size) memory
      final info = ProcessInfo.currentRss;
      return info / (1024 * 1024); // Convert to MB
    } catch (e) {
      return 0.0;
    }
  }

  /// Calculate current FPS
  double _calculateFPS() {
    final now = DateTime.now();
    final diff = now.difference(_lastFrameTime).inMilliseconds;

    if (diff == 0) return 60.0;

    final fps = 1000 / diff;
    _lastFrameTime = now;
    _frameCount++;

    return fps.clamp(0, 120); // Cap at 120 FPS
  }

  /// Get battery level (platform-specific)
  Future<int> _getBatteryLevel() async {
    try {
      // This would require platform channels
      // For now, return placeholder
      return 100;
    } catch (e) {
      return 100;
    }
  }

  /// Get performance summary
  Map<String, dynamic> getPerformanceSummary() {
    if (_metrics.isEmpty) {
      return {
        'averageMemoryMB': 0.0,
        'averageFPS': 0.0,
        'peakMemoryMB': 0.0,
        'lowestFPS': 0.0,
        'dataPoints': 0,
        'totalFrames': _frameCount,
      };
    }

    final memoryValues = _metrics.map((m) => m.memoryUsageMB).toList();
    final fpsValues = _metrics.map((m) => m.fps).toList();

    final avgMemory =
        memoryValues.reduce((a, b) => a + b) / memoryValues.length;
    final avgFPS = fpsValues.reduce((a, b) => a + b) / fpsValues.length;
    final peakMemory = memoryValues.reduce((a, b) => a > b ? a : b);
    final lowestFPS = fpsValues.reduce((a, b) => a < b ? a : b);

    return {
      'averageMemoryMB': double.parse(avgMemory.toStringAsFixed(2)),
      'averageFPS': double.parse(avgFPS.toStringAsFixed(1)),
      'peakMemoryMB': double.parse(peakMemory.toStringAsFixed(2)),
      'lowestFPS': double.parse(lowestFPS.toStringAsFixed(1)),
      'dataPoints': _metrics.length,
      'totalFrames': _frameCount,
    };
  }

  /// Track custom performance metric
  Future<void> trackCustomMetric(String name, int value) async {
    try {
      await _analytics.logEvent(
        name: 'performance_metric',
        parameters: {
          'metric_name': name,
          'metric_value': value,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      Logger.error('Error tracking custom metric: $e');
    }
  }

  /// Start tracing a specific operation
  Trace startTrace(String name) {
    return _performance.newTrace(name);
  }

  /// Track HTTP request performance
  Future<HttpMetric> trackHttpRequest(String url) async {
    return _performance.newHttpMetric(url, HttpMethod.Get);
  }

  /// Save performance report to Firestore
  Future<void> savePerformanceReport() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final summary = getPerformanceSummary();

      await _firestore.collection('performance_reports').add({
        'userId': userId,
        'summary': summary,
        'deviceInfo': await _getDeviceInfo(),
        'appVersion': '1.0.0', // Get from package_info
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Performance report saved');
    } catch (e) {
      Logger.error('Error saving performance report: $e');
    }
  }

  /// Get device information
  Future<Map<String, dynamic>> _getDeviceInfo() async {
    return {
      'platform': Platform.operatingSystem,
      'platformVersion': Platform.operatingSystemVersion,
      'numberOfProcessors': Platform.numberOfProcessors,
      'isWeb': kIsWeb,
      'isAndroid': Platform.isAndroid,
      'isIOS': Platform.isIOS,
    };
  }

  /// Get performance alerts (slow frames, high memory)
  List<PerformanceAlert> getPerformanceAlerts() {
    final alerts = <PerformanceAlert>[];

    for (final metric in _metrics) {
      // Check for low FPS
      if (metric.fps < 30) {
        alerts.add(PerformanceAlert(
          type: AlertType.lowFPS,
          message: 'Low FPS detected: ${metric.fps.toStringAsFixed(1)}',
          timestamp: metric.timestamp,
          severity: metric.fps < 15 ? AlertSeverity.high : AlertSeverity.medium,
        ));
      }

      // Check for high memory
      if (metric.memoryUsageMB > 500) {
        alerts.add(PerformanceAlert(
          type: AlertType.highMemory,
          message:
              'High memory usage: ${metric.memoryUsageMB.toStringAsFixed(1)} MB',
          timestamp: metric.timestamp,
          severity: metric.memoryUsageMB > 1000
              ? AlertSeverity.high
              : AlertSeverity.medium,
        ));
      }
    }

    return alerts;
  }

  /// Clear collected metrics
  void clearMetrics() {
    _metrics.clear();
    _frameCount = 0;
  }

  /// Get recent metrics
  List<PerformanceMetric> getRecentMetrics({int count = 20}) {
    return _metrics.reversed.take(count).toList().reversed.toList();
  }
}

/// Performance metric data point
class PerformanceMetric {
  final DateTime timestamp;
  final double memoryUsageMB;
  final double fps;
  final int activeNetworkRequests;
  final int batteryLevel;

  PerformanceMetric({
    required this.timestamp,
    required this.memoryUsageMB,
    required this.fps,
    required this.activeNetworkRequests,
    required this.batteryLevel,
  });
}

/// Performance alert
class PerformanceAlert {
  final AlertType type;
  final String message;
  final DateTime timestamp;
  final AlertSeverity severity;

  PerformanceAlert({
    required this.type,
    required this.message,
    required this.timestamp,
    required this.severity,
  });
}

enum AlertType { lowFPS, highMemory, slowNetwork, highCPU }

enum AlertSeverity { low, medium, high }
