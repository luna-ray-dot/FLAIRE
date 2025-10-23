import 'package:flutter/material.dart';
import 'dart:async';
import '../../services/mobile_optimization_integration_service.dart';
import '../../services/offline_sync_enhancement_service.dart';
import '../../services/performance_monitoring_service.dart';
import '../../services/mobile_ui_optimization_service.dart';

/// Performance dashboard widget
class PerformanceDashboardWidget extends StatefulWidget {
  final bool showFPS;
  final bool showMemory;
  final bool showBattery;
  final bool showSync;

  const PerformanceDashboardWidget({
    super.key,
    this.showFPS = true,
    this.showMemory = true,
    this.showBattery = true,
    this.showSync = true,
  });

  @override
  State<PerformanceDashboardWidget> createState() =>
      _PerformanceDashboardWidgetState();
}

class _PerformanceDashboardWidgetState
    extends State<PerformanceDashboardWidget> {
  final _mobileOptimization = MobileOptimizationIntegrationService();
  final _performanceMonitoring = PerformanceMonitoringService();
  final _syncService = OfflineSyncEnhancementService();

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final performanceSummary = _mobileOptimization.getPerformanceSummary();
    final fpsSummary = _performanceMonitoring.getFPSStatistics();
    final syncHealth = _syncService.getSyncHealth();

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Performance Dashboard',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (widget.showFPS) ...[
              _buildFPSSection(fpsSummary),
              const Divider(),
            ],
            if (widget.showMemory) ...[
              _buildMemorySection(performanceSummary),
              const Divider(),
            ],
            if (widget.showBattery) ...[
              _buildBatterySection(performanceSummary),
              const Divider(),
            ],
            if (widget.showSync) ...[
              _buildSyncSection(syncHealth),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFPSSection(Map<String, dynamic> fpsSummary) {
    final currentFPS = fpsSummary['current'] ?? 0.0;
    final avgFPS = fpsSummary['average'] ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Frame Rate (FPS)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Current: ${currentFPS.toStringAsFixed(1)}'),
            Text('Average: ${avgFPS.toStringAsFixed(1)}'),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: currentFPS / 60.0,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(
            currentFPS >= 55 ? Colors.green : Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildMemorySection(Map<String, dynamic> summary) {
    final avgMemory = summary['averageMemory'] ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Memory Usage',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text('Average: ${avgMemory.toStringAsFixed(1)} MB'),
      ],
    );
  }

  Widget _buildBatterySection(Map<String, dynamic> summary) {
    final avgBattery = summary['averageBattery'] ?? 0;
    final batteryState = summary['batteryState'] ?? 'unknown';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Battery',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Level: $avgBattery%'),
            Text('State: $batteryState'),
          ],
        ),
      ],
    );
  }

  Widget _buildSyncSection(Map<String, dynamic> health) {
    final status = health['status'] ?? 'unknown';
    final pending = health['pendingCount'] ?? 0;

    Color statusColor;
    switch (status) {
      case 'healthy':
        statusColor = Colors.green;
        break;
      case 'warning':
        statusColor = Colors.orange;
        break;
      case 'error':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.grey;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sync Status',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(status.toUpperCase()),
              ],
            ),
            Text('Pending: $pending'),
          ],
        ),
      ],
    );
  }
}

/// Battery optimization widget
class BatteryOptimizationWidget extends StatefulWidget {
  const BatteryOptimizationWidget({super.key});

  @override
  State<BatteryOptimizationWidget> createState() =>
      _BatteryOptimizationWidgetState();
}

class _BatteryOptimizationWidgetState extends State<BatteryOptimizationWidget> {
  final _service = MobileOptimizationIntegrationService();

  @override
  Widget build(BuildContext context) {
    final recommendations = _service.getOptimizationRecommendations();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Battery Optimization',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            if (recommendations.isNotEmpty) ...[
              Text(
                'Recommendations',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...recommendations.map((rec) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      children: [
                        const Icon(Icons.lightbulb_outline, size: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text(rec)),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

/// Sync status widget
class SyncStatusWidget extends StatefulWidget {
  final bool showDetails;

  const SyncStatusWidget({
    super.key,
    this.showDetails = false,
  });

  @override
  State<SyncStatusWidget> createState() => _SyncStatusWidgetState();
}

class _SyncStatusWidgetState extends State<SyncStatusWidget> {
  final _service = OfflineSyncEnhancementService();
  bool _isSyncing = false;

  @override
  Widget build(BuildContext context) {
    final health = _service.getSyncHealth();
    final status = health['status'] ?? 'unknown';
    final pending = health['pendingCount'] ?? 0;

    return Card(
      child: ListTile(
        leading: _buildStatusIcon(status),
        title: Text('Sync Status: ${status.toUpperCase()}'),
        subtitle:
            widget.showDetails ? Text('Pending operations: $pending') : null,
        trailing: _isSyncing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : IconButton(
                icon: const Icon(Icons.sync),
                onPressed: _handleSyncPress,
              ),
      ),
    );
  }

  Widget _buildStatusIcon(String status) {
    IconData icon;
    Color color;

    switch (status) {
      case 'healthy':
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case 'warning':
        icon = Icons.warning;
        color = Colors.orange;
        break;
      case 'error':
        icon = Icons.error;
        color = Colors.red;
        break;
      case 'syncing':
        icon = Icons.sync;
        color = Colors.blue;
        break;
      default:
        icon = Icons.cloud_off;
        color = Colors.grey;
    }

    return Icon(icon, color: color);
  }

  Future<void> _handleSyncPress() async {
    setState(() => _isSyncing = true);

    try {
      await _service.forceSync();
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }
}

/// Memory usage widget
class MemoryUsageWidget extends StatefulWidget {
  const MemoryUsageWidget({super.key});

  @override
  State<MemoryUsageWidget> createState() => _MemoryUsageWidgetState();
}

class _MemoryUsageWidgetState extends State<MemoryUsageWidget> {
  final _service = MobileOptimizationIntegrationService();

  @override
  Widget build(BuildContext context) {
    final summary = _service.getPerformanceSummary();
    final avgMemory = summary['averageMemory'] ?? 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Memory Usage',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${avgMemory.toStringAsFixed(1)} MB',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: avgMemory / 500.0,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                avgMemory < 200 ? Colors.green : Colors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Optimization settings widget
class OptimizationSettingsWidget extends StatefulWidget {
  const OptimizationSettingsWidget({super.key});

  @override
  State<OptimizationSettingsWidget> createState() =>
      _OptimizationSettingsWidgetState();
}

class _OptimizationSettingsWidgetState
    extends State<OptimizationSettingsWidget> {
  final _performanceMonitoring = PerformanceMonitoringService();
  final _syncService = OfflineSyncEnhancementService();
  final _uiOptimization = MobileUIOptimizationService();

  @override
  Widget build(BuildContext context) {
    final perfSettings = _performanceMonitoring.getMonitoringSettings();
    final syncSettings = _syncService.getSyncSettings();
    final uiSettings = _uiOptimization.getOptimizationSettings();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Optimization Settings',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Track FPS'),
              value: perfSettings['trackFPS'] ?? false,
              onChanged: (value) {
                _performanceMonitoring.enableFPSTracking(value);
                setState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Track Route Performance'),
              value: perfSettings['trackRoutePerformance'] ?? false,
              onChanged: (value) {
                _performanceMonitoring.enableRoutePerformanceTracking(value);
                setState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Background Sync'),
              value: syncSettings['backgroundSyncEnabled'] ?? false,
              onChanged: (value) {
                _syncService.enableBackgroundSync(value);
                setState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Haptic Feedback'),
              value: uiSettings['hapticFeedback'] ?? false,
              onChanged: (value) {
                _uiOptimization.enableHapticFeedback(value);
                setState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Enforce Minimum Touch Targets'),
              value: uiSettings['minTouchTargets'] ?? false,
              onChanged: (value) {
                _uiOptimization.enforceMinTouchTargets(value);
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Responsive grid widget
class ResponsiveGridWidget extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const ResponsiveGridWidget({
    super.key,
    required this.children,
    this.spacing = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    final uiService = MobileUIOptimizationService();
    final screenWidth = MediaQuery.of(context).size.width;
    final columnCount = uiService.getGridColumnCount(screenWidth);

    return GridView.count(
      crossAxisCount: columnCount,
      crossAxisSpacing: spacing,
      mainAxisSpacing: spacing,
      children: children,
    );
  }
}

/// Optimized touch target wrapper
class OptimizedTouchTarget extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool enforceMinimumSize;

  const OptimizedTouchTarget({
    super.key,
    required this.child,
    this.onTap,
    this.enforceMinimumSize = true,
  });

  @override
  Widget build(BuildContext context) {
    final uiService = MobileUIOptimizationService();

    return GestureDetector(
      onTap: () {
        if (onTap != null) {
          uiService.provideHapticFeedback(
            type: HapticFeedbackType.selection,
          );
          onTap!();
        }
      },
      child: Container(
        constraints: enforceMinimumSize
            ? const BoxConstraints(
                minWidth: MobileUIOptimizationService.minTouchTargetSize,
                minHeight: MobileUIOptimizationService.minTouchTargetSize,
              )
            : null,
        child: child,
      ),
    );
  }
}

/// Performance metrics chart widget
class PerformanceMetricsChartWidget extends StatelessWidget {
  final String metricType;

  const PerformanceMetricsChartWidget({
    super.key,
    required this.metricType,
  });

  @override
  Widget build(BuildContext context) {
    final service = PerformanceMonitoringService();
    final summary = service.getPerformanceSummary();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Performance Metrics',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Text('Total Issues: ${summary['totalIssues'] ?? 0}'),
            const SizedBox(height: 8),
            if (summary['issuesByType'] != null) ...[
              ...((summary['issuesByType'] as Map<String, dynamic>)
                  .entries
                  .map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key),
                            Text('${e.value}'),
                          ],
                        ),
                      ))),
            ],
          ],
        ),
      ),
    );
  }
}
