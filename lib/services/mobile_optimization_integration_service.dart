import 'dart:async';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';

/// Mobile optimization integration service
/// Handles performance monitoring, memory management, and battery optimization
class MobileOptimizationIntegrationService {
  factory MobileOptimizationIntegrationService() => _instance;
  MobileOptimizationIntegrationService._internal();
  static final MobileOptimizationIntegrationService _instance =
      MobileOptimizationIntegrationService._internal();

  final Battery _battery = Battery();
  final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();
  late SharedPreferences _prefs;

  bool _isInitialized = false;
  StreamSubscription<BatteryState>? _batteryStateSubscription;

  // Performance metrics
  final List<PerformanceMetric> _performanceMetrics = [];
  final Map<String, int> _memorySnapshots = {};

  // Optimization settings
  bool _batteryOptimizationEnabled = true;
  bool _memoryOptimizationEnabled = true;
  bool _performanceMonitoringEnabled = true;

  // Device information
  Map<String, dynamic> _deviceInfoData = {};
  BatteryState _batteryState = BatteryState.unknown;
  int _batteryLevel = 100;

  /// Initialize mobile optimization service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _prefs = await SharedPreferences.getInstance();

      // Load settings
      await _loadOptimizationSettings();

      // Get device information
      await _getDeviceInfo();

      // Monitor battery
      await _monitorBattery();

      // Start performance monitoring
      if (_performanceMonitoringEnabled) {
        _startPerformanceMonitoring();
      }

      _isInitialized = true;
      Logger.info('Mobile optimization service initialized');
    } catch (e) {
      Logger.error('Error initializing mobile optimization service: $e');
      rethrow;
    }
  }

  /// Load optimization settings
  Future<void> _loadOptimizationSettings() async {
    try {
      _batteryOptimizationEnabled =
          _prefs.getBool('battery_optimization_enabled') ?? true;
      _memoryOptimizationEnabled =
          _prefs.getBool('memory_optimization_enabled') ?? true;
      _performanceMonitoringEnabled =
          _prefs.getBool('performance_monitoring_enabled') ?? true;

      Logger.info('Loaded optimization settings');
    } catch (e) {
      Logger.error('Error loading optimization settings: $e');
    }
  }

  /// Get device information
  Future<void> _getDeviceInfo() async {
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfoPlugin.androidInfo;
        _deviceInfoData = {
          'platform': 'Android',
          'model': androidInfo.model,
          'manufacturer': androidInfo.manufacturer,
          'version': androidInfo.version.release,
          'sdkInt': androidInfo.version.sdkInt,
          'isPhysicalDevice': androidInfo.isPhysicalDevice,
        };
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfoPlugin.iosInfo;
        _deviceInfoData = {
          'platform': 'iOS',
          'model': iosInfo.model,
          'name': iosInfo.name,
          'systemVersion': iosInfo.systemVersion,
          'isPhysicalDevice': iosInfo.isPhysicalDevice,
        };
      }

      Logger.info(
          'Device info: ${_deviceInfoData['platform']} ${_deviceInfoData['model']}');
    } catch (e) {
      Logger.error('Error getting device info: $e');
    }
  }

  /// Monitor battery state
  Future<void> _monitorBattery() async {
    try {
      // Get current battery level
      _batteryLevel = await _battery.batteryLevel;

      // Monitor battery state changes
      _batteryStateSubscription = _battery.onBatteryStateChanged.listen(
        (BatteryState state) {
          _batteryState = state;
          _handleBatteryStateChange(state);
        },
      );

      Logger.info('Battery monitoring started. Level: $_batteryLevel%');
    } catch (e) {
      Logger.error('Error monitoring battery: $e');
    }
  }

  /// Handle battery state changes
  void _handleBatteryStateChange(BatteryState state) {
    Logger.info('Battery state changed: $state');

    if (!_batteryOptimizationEnabled) return;

    switch (state) {
      case BatteryState.charging:
        // Enable full performance when charging
        _enableHighPerformanceMode();
        break;
      case BatteryState.full:
        // Maintain performance when fully charged
        _enableHighPerformanceMode();
        break;
      case BatteryState.discharging:
        // Check battery level for optimization
        _checkBatteryLevelOptimization();
        break;
      case BatteryState.connectedNotCharging:
        // Connected but not charging - maintain current mode
        break;
      case BatteryState.unknown:
        break;
    }
  }

  /// Check battery level and optimize accordingly
  Future<void> _checkBatteryLevelOptimization() async {
    try {
      final level = await _battery.batteryLevel;
      _batteryLevel = level;

      if (level < 20) {
        // Critical battery - enable aggressive power saving
        await _enablePowerSavingMode(aggressive: true);
      } else if (level < 50) {
        // Low battery - enable moderate power saving
        await _enablePowerSavingMode(aggressive: false);
      } else {
        // Normal battery - balanced mode
        await _enableBalancedMode();
      }
    } catch (e) {
      Logger.error('Error checking battery level: $e');
    }
  }

  /// Enable high performance mode
  Future<void> _enableHighPerformanceMode() async {
    try {
      await _prefs.setString('performance_mode', 'high');
      Logger.info('High performance mode enabled');
    } catch (e) {
      Logger.error('Error enabling high performance mode: $e');
    }
  }

  /// Enable power saving mode
  Future<void> _enablePowerSavingMode({required bool aggressive}) async {
    try {
      final mode = aggressive ? 'power_saving_aggressive' : 'power_saving';
      await _prefs.setString('performance_mode', mode);

      Logger.info('Power saving mode enabled (aggressive: $aggressive)');
    } catch (e) {
      Logger.error('Error enabling power saving mode: $e');
    }
  }

  /// Enable balanced mode
  Future<void> _enableBalancedMode() async {
    try {
      await _prefs.setString('performance_mode', 'balanced');
      Logger.info('Balanced mode enabled');
    } catch (e) {
      Logger.error('Error enabling balanced mode: $e');
    }
  }

  /// Start performance monitoring
  void _startPerformanceMonitoring() {
    // Monitor performance metrics every 5 seconds
    Timer.periodic(const Duration(seconds: 5), (timer) {
      _capturePerformanceMetric();
    });

    Logger.info('Performance monitoring started');
  }

  /// Capture performance metric
  void _capturePerformanceMetric() {
    try {
      final metric = PerformanceMetric(
        timestamp: DateTime.now(),
        memoryUsage: _getMemoryUsage(),
        frameRate: _getFrameRate(),
        batteryLevel: _batteryLevel,
        batteryState: _batteryState.toString(),
      );

      _performanceMetrics.add(metric);

      // Keep only last 100 metrics
      if (_performanceMetrics.length > 100) {
        _performanceMetrics.removeAt(0);
      }
    } catch (e) {
      Logger.error('Error capturing performance metric: $e');
    }
  }

  /// Get current memory usage (approximation)
  double _getMemoryUsage() {
    // This is a placeholder - actual implementation would use platform-specific APIs
    return 0.0;
  }

  /// Get current frame rate (approximation)
  double _getFrameRate() {
    // This is a placeholder - actual implementation would use Flutter DevTools APIs
    return 60.0;
  }

  /// Record memory snapshot
  Future<void> recordMemorySnapshot(String tag) async {
    try {
      final usage = _getMemoryUsage();
      _memorySnapshots[tag] = usage.toInt();

      Logger.info('Memory snapshot: $tag = ${usage}MB');
    } catch (e) {
      Logger.error('Error recording memory snapshot: $e');
    }
  }

  /// Get performance summary
  Map<String, dynamic> getPerformanceSummary() {
    try {
      if (_performanceMetrics.isEmpty) {
        return {
          'avgMemoryUsage': 0.0,
          'avgFrameRate': 0.0,
          'metricsCount': 0,
        };
      }

      final avgMemory = _performanceMetrics
              .map((m) => m.memoryUsage)
              .reduce((a, b) => a + b) /
          _performanceMetrics.length;

      final avgFrameRate =
          _performanceMetrics.map((m) => m.frameRate).reduce((a, b) => a + b) /
              _performanceMetrics.length;

      return {
        'avgMemoryUsage': avgMemory,
        'avgFrameRate': avgFrameRate,
        'metricsCount': _performanceMetrics.length,
        'batteryLevel': _batteryLevel,
        'batteryState': _batteryState.toString(),
        'deviceInfo': _deviceInfoData,
      };
    } catch (e) {
      Logger.error('Error getting performance summary: $e');
      return {};
    }
  }

  /// Get optimization recommendations
  List<String> getOptimizationRecommendations() {
    final recommendations = <String>[];

    try {
      // Battery recommendations
      if (_batteryLevel < 20) {
        recommendations
            .add('Battery critically low - enable power saving mode');
      } else if (_batteryLevel < 50) {
        recommendations.add('Consider enabling power saving mode');
      }

      // Memory recommendations
      if (_performanceMetrics.isNotEmpty) {
        final avgMemory = _performanceMetrics
                .map((m) => m.memoryUsage)
                .reduce((a, b) => a + b) /
            _performanceMetrics.length;

        if (avgMemory > 500) {
          recommendations.add('High memory usage detected - clear cache');
        }
      }

      // Frame rate recommendations
      if (_performanceMetrics.isNotEmpty) {
        final avgFrameRate = _performanceMetrics
                .map((m) => m.frameRate)
                .reduce((a, b) => a + b) /
            _performanceMetrics.length;

        if (avgFrameRate < 50) {
          recommendations.add('Low frame rate detected - reduce animations');
        }
      }

      return recommendations;
    } catch (e) {
      Logger.error('Error getting optimization recommendations: $e');
      return [];
    }
  }

  /// Clear performance metrics
  void clearPerformanceMetrics() {
    _performanceMetrics.clear();
    _memorySnapshots.clear();
    Logger.info('Performance metrics cleared');
  }

  /// Enable battery optimization
  Future<void> enableBatteryOptimization(bool enable) async {
    try {
      _batteryOptimizationEnabled = enable;
      await _prefs.setBool('battery_optimization_enabled', enable);

      if (enable) {
        await _checkBatteryLevelOptimization();
      }

      Logger.info('Battery optimization ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling battery optimization: $e');
    }
  }

  /// Enable memory optimization
  Future<void> enableMemoryOptimization(bool enable) async {
    try {
      _memoryOptimizationEnabled = enable;
      await _prefs.setBool('memory_optimization_enabled', enable);

      Logger.info('Memory optimization ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling memory optimization: $e');
    }
  }

  /// Enable performance monitoring
  Future<void> enablePerformanceMonitoring(bool enable) async {
    try {
      _performanceMonitoringEnabled = enable;
      await _prefs.setBool('performance_monitoring_enabled', enable);

      if (enable) {
        _startPerformanceMonitoring();
      }

      Logger.info('Performance monitoring ${enable ? "enabled" : "disabled"}');
    } catch (e) {
      Logger.error('Error toggling performance monitoring: $e');
    }
  }

  /// Get mobile optimization settings
  Map<String, bool> getOptimizationSettings() {
    return {
      'batteryOptimizationEnabled': _batteryOptimizationEnabled,
      'memoryOptimizationEnabled': _memoryOptimizationEnabled,
      'performanceMonitoringEnabled': _performanceMonitoringEnabled,
    };
  }

  /// Get device information
  Map<String, dynamic> getDeviceInfo() {
    return Map<String, dynamic>.from(_deviceInfoData);
  }

  /// Get battery information
  Map<String, dynamic> getBatteryInfo() {
    return {
      'level': _batteryLevel,
      'state': _batteryState.toString(),
      'isCharging': _batteryState == BatteryState.charging,
      'isFull': _batteryState == BatteryState.full,
    };
  }

  /// Dispose
  void dispose() {
    _batteryStateSubscription?.cancel();
  }
}

/// Performance metric model
class PerformanceMetric {
  final DateTime timestamp;
  final double memoryUsage;
  final double frameRate;
  final int batteryLevel;
  final String batteryState;

  PerformanceMetric({
    required this.timestamp,
    required this.memoryUsage,
    required this.frameRate,
    required this.batteryLevel,
    required this.batteryState,
  });

  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'memoryUsage': memoryUsage,
      'frameRate': frameRate,
      'batteryLevel': batteryLevel,
      'batteryState': batteryState,
    };
  }
}
