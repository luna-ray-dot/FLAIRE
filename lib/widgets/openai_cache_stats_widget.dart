import 'package:flutter/material.dart';
import '../services/ai/openai_cache_service.dart';

/// Widget to display OpenAI cache statistics and savings
///
/// Shows:
/// - Cache hit rate
/// - Total cost saved
/// - API calls avoided
/// - Cache performance
class OpenAICacheStatsWidget extends StatefulWidget {
  const OpenAICacheStatsWidget({super.key});

  @override
  State<OpenAICacheStatsWidget> createState() => _OpenAICacheStatsWidgetState();
}

class _OpenAICacheStatsWidgetState extends State<OpenAICacheStatsWidget> {
  late OpenAICacheService _cacheService;
  CacheStatistics? _stats;

  @override
  void initState() {
    super.initState();
    _cacheService = OpenAICacheService.instance;
    _loadStats();
  }

  void _loadStats() {
    setState(() {
      _stats = _cacheService.getStatistics();
    });
  }

  Future<void> _resetStats() async {
    await _cacheService.resetStatistics();
    _loadStats();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Statistics reset successfully')),
      );
    }
  }

  Future<void> _clearCache() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Cache?'),
        content:
            const Text('This will clear all cached responses. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _cacheService.clear();
      _loadStats();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cache cleared successfully')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.savings, color: Colors.green, size: 32),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OpenAI Cache Statistics',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Save up to 80% on API costs',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadStats,
                  tooltip: 'Refresh',
                ),
              ],
            ),
            const Divider(height: 32),

            // Cost Savings (Main highlight)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade400, Colors.green.shade600],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Cost Saved',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Real money saved',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '\$${_stats!.costSaved.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Statistics Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.5,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _buildStatCard(
                  icon: Icons.check_circle,
                  label: 'Cache Hits',
                  value: _stats!.totalHits.toString(),
                  color: Colors.green,
                ),
                _buildStatCard(
                  icon: Icons.cancel,
                  label: 'Cache Misses',
                  value: _stats!.totalMisses.toString(),
                  color: Colors.orange,
                ),
                _buildStatCard(
                  icon: Icons.percent,
                  label: 'Hit Rate',
                  value: '${_stats!.costReductionPercent.toStringAsFixed(1)}%',
                  color: Colors.blue,
                ),
                _buildStatCard(
                  icon: Icons.api,
                  label: 'Calls Avoided',
                  value: _stats!.callsAvoided.toString(),
                  color: Colors.purple,
                ),
                _buildStatCard(
                  icon: Icons.speed,
                  label: 'Total API Calls',
                  value: _stats!.totalCalls.toString(),
                  color: Colors.indigo,
                ),
                _buildStatCard(
                  icon: Icons.memory,
                  label: 'Memory Cache',
                  value: '${_stats!.memoryCacheSize} items',
                  color: Colors.teal,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Performance Indicator
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cache Performance',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${_stats!.costReductionPercent.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _stats!.hitRate > 0.7
                            ? Colors.green
                            : _stats!.hitRate > 0.4
                                ? Colors.orange
                                : Colors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _stats!.hitRate,
                    minHeight: 12,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _stats!.hitRate > 0.7
                          ? Colors.green
                          : _stats!.hitRate > 0.4
                              ? Colors.orange
                              : Colors.red,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _stats!.hitRate > 0.7
                      ? '🎉 Excellent cache performance!'
                      : _stats!.hitRate > 0.4
                          ? '⚡ Good cache performance'
                          : '💡 Cache warming up...',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _resetStats,
                    icon: const Icon(Icons.restore, size: 18),
                    label: const Text('Reset Stats'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _clearCache,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Clear Cache'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Info Text
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 16, color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Cache is automatically cleared after 24 hours. Reset stats to track new savings period.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
