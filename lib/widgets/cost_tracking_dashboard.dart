import 'package:flutter/material.dart';
import '../services/ai/openai_cache_service.dart';
import '../services/firestore_optimization_service.dart';
import '../services/firestore_write_optimizer.dart';
import '../services/storage_optimizer_service.dart';
import '../services/ai_content_cache_service.dart';
import '../services/storage_cleanup_service.dart';
import '../helpers/static_maps_helper.dart';

/// Comprehensive cost tracking dashboard widget
/// Shows real-time savings across all optimization services
class CostTrackingDashboard extends StatefulWidget {
  const CostTrackingDashboard({super.key});

  @override
  State<CostTrackingDashboard> createState() => _CostTrackingDashboardState();
}

class _CostTrackingDashboardState extends State<CostTrackingDashboard> {
  late final OpenAICacheService _openAICache;
  late final FirestoreOptimizationService _firestoreOpt;
  late final FirestoreWriteOptimizer _writeOpt;
  late final StorageOptimizerService _storageOpt;
  late final AIContentCacheService _aiContentCache;
  late final StorageCleanupService _storageCleanup;
  late final StaticMapsHelper _mapsHelper;

  @override
  void initState() {
    super.initState();
    _openAICache = OpenAICacheService.instance;
    _firestoreOpt = FirestoreOptimizationService();
    _writeOpt = FirestoreWriteOptimizer();
    _storageOpt = StorageOptimizerService();
    _aiContentCache = AIContentCacheService();
    _storageCleanup = StorageCleanupService();
    _mapsHelper = StaticMapsHelper();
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
            // Header
            const Row(
              children: [
                Icon(Icons.savings, color: Colors.green, size: 32),
                SizedBox(width: 12),
                Text(
                  '💰 Cost Optimization Dashboard',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Total Savings Card
            _buildTotalSavingsCard(),
            const SizedBox(height: 16),

            // Individual Service Cards
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.5,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildOpenAICacheCard(),
                _buildServiceCard(
                  'Firestore Reads',
                  Icons.cloud_download,
                  Colors.orange,
                  _firestoreOpt.getStatistics(),
                ),
                _buildServiceCard(
                  'Firestore Writes',
                  Icons.cloud_upload,
                  Colors.purple,
                  _writeOpt.getStatistics(),
                ),
                _buildServiceCard(
                  'Storage Compression',
                  Icons.compress,
                  Colors.teal,
                  _storageOpt.getStatistics(),
                ),
                _buildServiceCard(
                  'AI Content Cache',
                  Icons.image,
                  Colors.pink,
                  _aiContentCache.getStatistics(),
                ),
                _buildServiceCard(
                  'Storage Cleanup',
                  Icons.delete_sweep,
                  Colors.red,
                  _storageCleanup.getStatistics(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _resetAllStats(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset Stats'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[300],
                    foregroundColor: Colors.black87,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _clearAllCaches(),
                  icon: const Icon(Icons.clear_all),
                  label: const Text('Clear Caches'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange[300],
                    foregroundColor: Colors.black87,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalSavingsCard() {
    final openAIStats = _openAICache.getStatistics();
    final firestoreReadStats = _firestoreOpt.getStatistics();
    final firestoreWriteStats = _writeOpt.getStatistics();
    final storageStats = _storageOpt.getStatistics();
    final aiContentStats = _aiContentCache.getStatistics();
    final cleanupStats = _storageCleanup.getStatistics();

    final totalSavings = _calculateTotalSavings([
      '\$${openAIStats.costSaved.toStringAsFixed(2)}',
      firestoreReadStats['estimatedSavings'],
      firestoreWriteStats['estimatedSavings'],
      storageStats['estimatedMonthlySavings'],
      aiContentStats['estimatedSavings'],
      cleanupStats['estimatedMonthlySavings'],
    ]);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.green, Colors.teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            'Total Cost Savings',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            totalSavings,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'This Month',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(
    String title,
    IconData icon,
    Color color,
    Map<String, dynamic> stats,
  ) {
    final savings = stats['estimatedSavings'] ??
        stats['costSaved'] ??
        stats['estimatedMonthlySavings'] ??
        '\$0.00';

    final metric = _getMainMetric(title, stats);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              savings,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              metric,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpenAICacheCard() {
    final stats = _openAICache.getStatistics();
    final savings = '\$${stats.costSaved.toStringAsFixed(2)}';
    final metric = '${stats.hitRate.toStringAsFixed(1)}% hit rate';

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.memory, color: Colors.blue, size: 28),
            const SizedBox(height: 8),
            const Text(
              'OpenAI Cache',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              savings,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            Text(
              metric,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMainMetric(String title, Map<String, dynamic> stats) {
    switch (title) {
      case 'Firestore Reads':
        return '${stats['cacheHitRate']} cached';
      case 'Firestore Writes':
        return '${stats['averageBatchSize']} batch size';
      case 'Storage Compression':
        return '${stats['compressionRatio']} compressed';
      case 'AI Content Cache':
        return '${stats['cacheHitRate']} hit rate';
      case 'Storage Cleanup':
        return '${stats['totalFilesDeleted']} files deleted';
      default:
        return '';
    }
  }

  String _calculateTotalSavings(List<dynamic> savingsStrings) {
    double total = 0.0;

    for (final saving in savingsStrings) {
      if (saving is String) {
        // Remove $ and parse
        final cleaned = saving.replaceAll('\$', '').replaceAll(',', '');
        total += double.tryParse(cleaned) ?? 0.0;
      }
    }

    return '\$${total.toStringAsFixed(2)}';
  }

  void _resetAllStats() {
    setState(() {
      _openAICache.resetStatistics();
      _firestoreOpt.resetStatistics();
      _writeOpt.resetStatistics();
      _storageOpt.resetStatistics();
      _aiContentCache.resetStatistics();
      _storageCleanup.resetStatistics();
      _mapsHelper.resetStatistics();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All statistics have been reset'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _clearAllCaches() async {
    setState(() {
      _openAICache.clear();
      _firestoreOpt.clearAllCaches();
      _aiContentCache.clearMemoryCache();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All caches have been cleared'),
        backgroundColor: Colors.orange,
      ),
    );
  }
}
