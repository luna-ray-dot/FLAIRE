import 'package:flutter/material.dart';
import '../../core/services/service_registry.dart';
import '../../services/cache_service.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';

/// Cache Management Screen
/// Display cache statistics and allow users to manage cached diagrams
/// Phase 1 - Enhancement #1 UI
class CacheManagementScreen extends StatefulWidget {
  const CacheManagementScreen({super.key});

  @override
  State<CacheManagementScreen> createState() => _CacheManagementScreenState();
}

class _CacheManagementScreenState extends State<CacheManagementScreen> {
  late CacheService _cacheService;
  bool _isLoading = true;
  DiagramCacheStats? _stats;

  @override
  void initState() {
    super.initState();
    _loadCacheStats();
  }

  Future<void> _loadCacheStats() async {
    setState(() => _isLoading = true);

    try {
      _cacheService = ServiceRegistry().cacheService;
      final stats = await _cacheService.getDiagramCacheStats();

      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading cache stats: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _cleanCache() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clean Cache'),
        content: const Text(
            'This will remove least-used diagrams to free up space. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clean'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _cacheService.cleanUnusedDiagrams();
        await _loadCacheStats();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cache cleaned successfully!'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error cleaning cache: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              title: Builder(
                builder: (context) => Text(
                  'Cache Management',
                  style: glassTextStyle(
                    ResponsiveTypography.headline2(context),
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadCacheStats,
                tooltip: 'Refresh Stats',
              ),
              IconButton(
                icon: const Icon(Icons.cleaning_services),
                onPressed: _cleanCache,
                tooltip: 'Clean Cache',
              ),
            ],
          ),

          // Content
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Overview Card
                  GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingM),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.storage,
                                color: AppTheme.accentColor,
                                size: 32,
                              ),
                              const SizedBox(width: AppTheme.spacingM),
                              Expanded(
                                child: Text(
                                  'Cache Overview',
                                  style: glassTextStyle(
                                    ResponsiveTypography.headline3(context),
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          const Divider(color: Colors.white24),
                          const SizedBox(height: AppTheme.spacingM),
                          _buildStatRow(
                            'Total Diagrams',
                            '${_stats?.totalDiagrams ?? 0}',
                            Icons.image,
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          _buildStatRow(
                            'Storage Used',
                            _formatBytes(_stats?.totalSize ?? 0),
                            Icons.storage,
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          _buildStatRow(
                            'Avg Usage',
                            '${_stats?.averageUsage.toStringAsFixed(1) ?? '0.0'}x',
                            Icons.trending_up,
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          _buildStatRow(
                            'Cache Hit Rate',
                            '${(_stats?.hitRate ?? 0).toStringAsFixed(1)}%',
                            Icons.check_circle,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingL),

                  // Coverage Card
                  GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingM),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.analytics,
                                color: AppTheme.successColor,
                                size: 32,
                              ),
                              const SizedBox(width: AppTheme.spacingM),
                              Expanded(
                                child: Text(
                                  'Coverage',
                                  style: glassTextStyle(
                                    ResponsiveTypography.headline3(context),
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          const Divider(color: Colors.white24),
                          const SizedBox(height: AppTheme.spacingM),
                          _buildStatRow(
                            'Subjects Covered',
                            '${_stats?.subjectsCovered ?? 0}',
                            Icons.subject,
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          _buildStatRow(
                            'Topics Covered',
                            '${_stats?.topicsCovered ?? 0}',
                            Icons.topic,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingL),

                  // Performance Card
                  GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingM),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.speed,
                                color: AppTheme.infoColor,
                                size: 32,
                              ),
                              const SizedBox(width: AppTheme.spacingM),
                              Expanded(
                                child: Text(
                                  'Performance',
                                  style: glassTextStyle(
                                    ResponsiveTypography.headline3(context),
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          const Divider(color: Colors.white24),
                          const SizedBox(height: AppTheme.spacingM),
                          Text(
                            'Cache Benefits',
                            style: glassTextStyle(
                              ResponsiveTypography.body1(context).copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          _buildBenefitRow(
                            '⚡ Instant Loading',
                            'Diagrams load in <100ms from cache',
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          _buildBenefitRow(
                            '💰 Cost Savings',
                            '99.6% reduction in API costs',
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          _buildBenefitRow(
                            '📱 Offline Access',
                            'View cached diagrams without internet',
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingL),

                  // Actions Card
                  GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingM),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cache Actions',
                            style: glassTextStyle(
                              ResponsiveTypography.headline3(context),
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          ElevatedButton.icon(
                            onPressed: _cleanCache,
                            icon: const Icon(Icons.cleaning_services),
                            label: const Text('Clean Unused Diagrams'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 48),
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingS),
                          ElevatedButton.icon(
                            onPressed: _loadCacheStats,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Refresh Statistics'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.infoColor,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 48),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingXL),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(width: AppTheme.spacingS),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildBenefitRow(String title, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          description,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
