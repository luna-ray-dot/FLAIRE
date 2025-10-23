import 'package:flutter/foundation.dart';
import 'service_registry.dart';
import '../providers/optimized_providers.dart';

/// Service initializer for managing service lifecycle and initialization
class ServiceInitializer {
  static final ServiceInitializer _instance = ServiceInitializer._internal();
  factory ServiceInitializer() => _instance;
  ServiceInitializer._internal();

  bool _initialized = false;
  final List<String> _initializedFeatures = [];

  /// Initialize all services
  Future<void> initialize() async {
    if (_initialized) return;

    debugPrint('ServiceInitializer: Starting service initialization...');

    try {
      // Initialize service registry
      await ServiceRegistry().initialize();

      // Preload critical services
      await ServiceRegistry().preloadCriticalServices();

      // Initialize core services
      await _initializeCoreServices();

      _initialized = true;
      debugPrint('ServiceInitializer: Service initialization completed');
    } catch (e) {
      debugPrint('ServiceInitializer: Failed to initialize services: $e');
      rethrow;
    }
  }

  /// Initialize core services
  Future<void> _initializeCoreServices() async {
    final coreServices = [
      'PerformanceService',
      'SoundService',
      'AccessibilityService',
      'MultilingualService',
      'OfflineModeService',
      'MobileFirstService',
      'AdvancedStudyToolsService',
      'MemoryTechniquesService',
    ];

    for (final serviceName in coreServices) {
      try {
        await _initializeService(serviceName);
      } catch (e) {
        debugPrint('ServiceInitializer: Failed to initialize $serviceName: $e');
        // Continue with other services
      }
    }
  }

  /// Initialize a specific service
  Future<void> _initializeService(String serviceName) async {
    // This would be implemented with actual service initialization
    // For now, just simulate initialization
    await Future.delayed(const Duration(milliseconds: 10));
    debugPrint('ServiceInitializer: Initialized $serviceName');
  }

  /// Initialize feature-specific services
  Future<void> initializeFeature(String feature) async {
    if (_initializedFeatures.contains(feature)) return;

    debugPrint('ServiceInitializer: Initializing $feature feature...');

    try {
      // Initialize feature providers
      await ProviderInitializationManager.initializeFeature(feature);

      _initializedFeatures.add(feature);
      debugPrint('ServiceInitializer: $feature feature initialized');
    } catch (e) {
      debugPrint('ServiceInitializer: Failed to initialize $feature: $e');
      rethrow;
    }
  }

  /// Check if services are initialized
  bool get isInitialized => _initialized;

  /// Check if feature is initialized
  bool isFeatureInitialized(String feature) {
    return _initializedFeatures.contains(feature);
  }

  /// Get initialization status
  Map<String, bool> getInitializationStatus() {
    return {
      'core': _initialized,
      ..._initializedFeatures
          .asMap()
          .map((index, feature) => MapEntry(feature, true)),
    };
  }

  /// Dispose all services
  Future<void> dispose() async {
    debugPrint('ServiceInitializer: Disposing services...');

    try {
      ServiceRegistry().dispose();
      ProviderInitializationManager.reset();

      _initialized = false;
      _initializedFeatures.clear();

      debugPrint('ServiceInitializer: Services disposed');
    } catch (e) {
      debugPrint('ServiceInitializer: Error disposing services: $e');
    }
  }

  /// Get service health status
  Map<String, dynamic> getHealthStatus() {
    final registry = ServiceRegistry();
    final registeredServices = registry.registeredServices;
    // LazyLoadingMonitor will be implemented when advanced monitoring is needed

    return {
      'initialized': _initialized,
      'registeredServices': registeredServices.length,
      'initializedFeatures': _initializedFeatures.length,
      // Service creation times will be tracked when LazyLoadingMonitor is added
    };
  }
}

/// Service health monitor
class ServiceHealthMonitor {
  static final Map<Type, DateTime> _lastHealthCheck = {};
  static final Map<Type, bool> _healthStatus = {};

  /// Check service health
  static Future<bool> checkServiceHealth<T>() async {
    try {
      final service = ServiceRegistry().get<T>();

      // Perform health check based on service type
      if (service is HealthCheckable) {
        final isHealthy = await service.healthCheck();
        _healthStatus[T] = isHealthy;
      } else {
        // Default health check - service exists and is accessible
        _healthStatus[T] = service != null;
      }

      _lastHealthCheck[T] = DateTime.now();
      return _healthStatus[T] ?? false;
    } catch (e) {
      _healthStatus[T] = false;
      _lastHealthCheck[T] = DateTime.now();
      return false;
    }
  }

  /// Get health status for all services
  static Map<Type, bool> getAllHealthStatus() {
    return Map.from(_healthStatus);
  }

  /// Get last health check time
  static DateTime? getLastHealthCheck<T>() {
    return _lastHealthCheck[T];
  }

  /// Reset health monitoring
  static void reset() {
    _lastHealthCheck.clear();
    _healthStatus.clear();
  }
}

/// Interface for services that can perform health checks
abstract class HealthCheckable {
  Future<bool> healthCheck();
}

/// Service metrics collector
class ServiceMetricsCollector {
  static final Map<Type, List<Duration>> _responseTimes = {};
  static final Map<Type, int> _errorCounts = {};
  static final Map<Type, int> _successCounts = {};

  /// Record service response time
  static void recordResponseTime<T>(Duration responseTime) {
    _responseTimes.putIfAbsent(T, () => []).add(responseTime);

    // Keep only last 100 measurements
    if (_responseTimes[T]!.length > 100) {
      _responseTimes[T]!.removeAt(0);
    }
  }

  /// Record service success
  static void recordSuccess<T>() {
    _successCounts[T] = (_successCounts[T] ?? 0) + 1;
  }

  /// Record service error
  static void recordError<T>() {
    _errorCounts[T] = (_errorCounts[T] ?? 0) + 1;
  }

  /// Get average response time for service
  static Duration? getAverageResponseTime<T>() {
    final times = _responseTimes[T];
    if (times == null || times.isEmpty) return null;

    final totalMs = times.map((d) => d.inMilliseconds).reduce((a, b) => a + b);
    return Duration(milliseconds: totalMs ~/ times.length);
  }

  /// Get average response time for service by Type
  static Duration? getAverageResponseTimeForType(Type type) {
    final times = _responseTimes[type];
    if (times == null || times.isEmpty) return null;

    final totalMs = times.map((d) => d.inMilliseconds).reduce((a, b) => a + b);
    return Duration(milliseconds: totalMs ~/ times.length);
  }

  /// Get success rate for service
  static double getSuccessRate<T>() {
    final successes = _successCounts[T] ?? 0;
    final errors = _errorCounts[T] ?? 0;
    final total = successes + errors;

    if (total == 0) return 0.0;
    return successes / total;
  }

  /// Get success rate for service by Type
  static double getSuccessRateForType(Type type) {
    final successes = _successCounts[type] ?? 0;
    final errors = _errorCounts[type] ?? 0;
    final total = successes + errors;

    if (total == 0) return 0.0;
    return successes / total;
  }

  /// Get all metrics
  static Map<String, dynamic> getAllMetrics() {
    final allServices = <Type>{};
    allServices.addAll(_responseTimes.keys);
    allServices.addAll(_successCounts.keys);
    allServices.addAll(_errorCounts.keys);

    return allServices.map((type) {
      final serviceName = type.toString();
      return MapEntry(serviceName, {
        'averageResponseTime':
            getAverageResponseTimeForType(type)?.inMilliseconds,
        'successRate': getSuccessRateForType(type),
        'totalRequests':
            (_successCounts[type] ?? 0) + (_errorCounts[type] ?? 0),
        'errorCount': _errorCounts[type] ?? 0,
      });
    }).fold<Map<String, dynamic>>({}, (map, entry) {
      map[entry.key] = entry.value;
      return map;
    });
  }

  /// Reset all metrics
  static void reset() {
    _responseTimes.clear();
    _errorCounts.clear();
    _successCounts.clear();
  }
}
