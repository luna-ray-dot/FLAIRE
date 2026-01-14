import 'package:flutter/material.dart';
import '../../core/services/service_registry.dart';
import '../../core/providers/lazy_provider.dart';

/// Debug widget for monitoring service performance and lazy loading
class ServicePerformanceWidget extends StatefulWidget {
  const ServicePerformanceWidget({super.key});

  @override
  State<ServicePerformanceWidget> createState() =>
      _ServicePerformanceWidgetState();
}

class _ServicePerformanceWidgetState extends State<ServicePerformanceWidget> {
  Map<Type, Duration> _creationTimes = {};
  Map<Type, int> _accessCounts = {};

  @override
  void initState() {
    super.initState();
    _updateMetrics();
  }

  void _updateMetrics() {
    setState(() {
      // LazyLoadingMonitor metrics will be integrated when monitoring system is implemented
      // For now, use empty maps - monitoring will be added in future performance optimization phase
      _creationTimes = {};
      _accessCounts = {};
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Service Performance Monitor',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _updateMetrics,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Service Registry Status
            _buildRegistryStatus(),
            const SizedBox(height: 16),

            // Service Creation Times
            _buildCreationTimes(),
            const SizedBox(height: 16),

            // Service Access Counts
            _buildAccessCounts(),
            const SizedBox(height: 16),

            // Performance Summary
            _buildPerformanceSummary(),
          ],
        ),
      ),
    );
  }

  Widget _buildRegistryStatus() {
    final registry = ServiceRegistry();
    final registeredServices = registry.registeredServices;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Service Registry Status',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text('Registered Services: ${registeredServices.length}'),
        Text('Initialized: ${registry.isInitialized}'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: registeredServices.take(10).map((type) {
            return Chip(
              label: Text(type.toString().split('.').last),
              backgroundColor: Colors.blue.shade100,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCreationTimes() {
    if (_creationTimes.isEmpty) {
      return const Text('No services created yet');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Service Creation Times',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ..._creationTimes.entries.map((entry) {
          final serviceName = entry.key.toString().split('.').last;
          final duration = entry.value;
          final color = duration.inMilliseconds > 100
              ? Colors.red
              : duration.inMilliseconds > 50
                  ? Colors.orange
                  : Colors.green;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(serviceName),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${duration.inMilliseconds}ms',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAccessCounts() {
    if (_accessCounts.isEmpty) {
      return const Text('No service access recorded');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Service Access Counts',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ..._accessCounts.entries.map((entry) {
          final serviceName = entry.key.toString().split('.').last;
          final count = entry.value;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(serviceName),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPerformanceSummary() {
    final totalServices = _creationTimes.length;
    final avgCreationTime = _creationTimes.values.isEmpty
        ? 0
        : _creationTimes.values
                .map((d) => d.inMilliseconds)
                .reduce((a, b) => a + b) /
            _creationTimes.length;

    final totalAccesses = _accessCounts.values.isEmpty
        ? 0
        : _accessCounts.values.reduce((a, b) => a + b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Performance Summary',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Total Services',
                '$totalServices',
                Icons.widgets,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                'Avg Creation Time',
                '${avgCreationTime.toStringAsFixed(1)}ms',
                Icons.timer,
                avgCreationTime > 100 ? Colors.red : Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Total Accesses',
                '$totalAccesses',
                Icons.touch_app,
                Colors.purple,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSummaryCard(
                'Memory Usage',
                _getMemoryUsage(),
                Icons.memory,
                Colors.orange,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _getMemoryUsage() {
    // This would be implemented with actual memory monitoring
    return '${(_creationTimes.length * 0.5).toStringAsFixed(1)}MB';
  }
}

/// Debug screen for service performance monitoring
class ServicePerformanceScreen extends StatelessWidget {
  const ServicePerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Performance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: () {
              LazyLoadingMonitor.reset();
            },
          ),
        ],
      ),
      body: const SingleChildScrollView(
        child: ServicePerformanceWidget(),
      ),
    );
  }
}
