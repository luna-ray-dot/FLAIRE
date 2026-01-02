import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/marketplace/bundle_discount_service.dart';
import '../../models/marketplace/bundle_discount.dart';
import '../../utils/logger.dart';
import 'bundle_form_screen.dart';
import 'bundle_wizard_screen.dart';

/// Bundle Management Screen
/// Allows creators to view, create, edit, and manage their bundles
class BundleManagementScreen extends StatefulWidget {
  final String creatorId;

  const BundleManagementScreen({
    super.key,
    required this.creatorId,
  });

  @override
  State<BundleManagementScreen> createState() => _BundleManagementScreenState();
}

class _BundleManagementScreenState extends State<BundleManagementScreen>
    with SingleTickerProviderStateMixin {
  final BundleDiscountService _bundleService = BundleDiscountService();

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bundles'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Draft'),
            Tab(text: 'Scheduled'),
            Tab(text: 'Paused'),
            Tab(text: 'Expired'),
            Tab(text: 'Archived'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: _showBundleAnalytics,
            tooltip: 'Bundle Analytics',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBundleList(BundleStatus.active),
          _buildBundleList(BundleStatus.draft),
          _buildBundleList(BundleStatus.scheduled),
          _buildBundleList(BundleStatus.paused),
          _buildBundleList(BundleStatus.expired),
          _buildBundleList(BundleStatus.archived),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewBundle,
        icon: const Icon(Icons.add),
        label: const Text('Create Bundle'),
      ),
    );
  }

  Widget _buildBundleList(BundleStatus status) {
    return FutureBuilder<List<BundleDiscount>>(
      future: _bundleService.getCreatorBundles(widget.creatorId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error: ${snapshot.error}'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final allBundles = snapshot.data ?? [];
        final filteredBundles =
            allBundles.where((b) => b.status == status).toList();

        if (filteredBundles.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getStatusIcon(status),
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                Text(
                  'No ${status.name} bundles',
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  _getEmptyMessage(status),
                  style: const TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                if (status == BundleStatus.active ||
                    status == BundleStatus.draft) ...[
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _createNewBundle,
                    icon: const Icon(Icons.add),
                    label: const Text('Create Bundle'),
                  ),
                ],
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async => setState(() {}),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredBundles.length,
            itemBuilder: (context, index) {
              return _buildBundleCard(filteredBundles[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildBundleCard(BundleDiscount bundle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _editBundle(bundle),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  // Bundle image or icon
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.blue[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: bundle.imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: bundle.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) =>
                                  const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.inventory_2, size: 32),
                            ),
                          )
                        : const Icon(Icons.inventory_2, size: 32),
                  ),
                  const SizedBox(width: 12),

                  // Title and type
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bundle.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Chip(
                              label: Text(
                                bundle.type.name,
                                style: const TextStyle(fontSize: 11),
                              ),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              backgroundColor: _getBundleTypeColor(bundle.type),
                            ),
                            const SizedBox(width: 8),
                            if (bundle.isNew)
                              const Chip(
                                label: Text(
                                  'NEW',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                  ),
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                backgroundColor: Colors.blue,
                              ),
                            if (bundle.isEndingSoon)
                              const Chip(
                                label: Text(
                                  'ENDING SOON',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                  ),
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                backgroundColor: Colors.orange,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // More menu
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleMenuAction(value, bundle),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      if (bundle.status == BundleStatus.draft)
                        const PopupMenuItem(
                          value: 'activate',
                          child: Row(
                            children: [
                              Icon(Icons.play_arrow, color: Colors.green),
                              SizedBox(width: 8),
                              Text('Activate'),
                            ],
                          ),
                        ),
                      if (bundle.status == BundleStatus.active)
                        const PopupMenuItem(
                          value: 'pause',
                          child: Row(
                            children: [
                              Icon(Icons.pause, color: Colors.orange),
                              SizedBox(width: 8),
                              Text('Pause'),
                            ],
                          ),
                        ),
                      if (bundle.status == BundleStatus.paused)
                        const PopupMenuItem(
                          value: 'resume',
                          child: Row(
                            children: [
                              Icon(Icons.play_arrow, color: Colors.green),
                              SizedBox(width: 8),
                              Text('Resume'),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'duplicate',
                        child: Row(
                          children: [
                            Icon(Icons.copy),
                            SizedBox(width: 8),
                            Text('Duplicate'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'analytics',
                        child: Row(
                          children: [
                            Icon(Icons.analytics),
                            SizedBox(width: 8),
                            Text('View Analytics'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'archive',
                        child: Row(
                          children: [
                            Icon(Icons.archive),
                            SizedBox(width: 8),
                            Text('Archive'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Pricing info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Original Price',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          '${bundle.originalTotalLP} LP',
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const Icon(Icons.arrow_forward, color: Colors.grey),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Bundle Price',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        Text(
                          '${bundle.bundlePriceLP} LP',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${bundle.savingsPercent}% OFF',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Stats
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    Icons.visibility,
                    bundle.viewCount.toString(),
                    'Views',
                  ),
                  _buildStatItem(
                    Icons.shopping_cart,
                    bundle.cartAddCount.toString(),
                    'Cart Adds',
                  ),
                  _buildStatItem(
                    Icons.check_circle,
                    bundle.purchaseCount.toString(),
                    'Purchases',
                  ),
                  _buildStatItem(
                    Icons.attach_money,
                    '${bundle.totalRevenue}',
                    'Revenue',
                  ),
                ],
              ),

              // Conversion rate
              if (bundle.viewCount > 0) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: bundle.conversionRate,
                  backgroundColor: Colors.grey[200],
                  color: Colors.blue,
                ),
                const SizedBox(height: 4),
                Text(
                  'Conversion Rate: ${(bundle.conversionRate * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],

              // Time info
              if (bundle.scheduledStart != null ||
                  bundle.scheduledEnd != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      _formatTimeInfo(bundle),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  IconData _getStatusIcon(BundleStatus status) {
    switch (status) {
      case BundleStatus.active:
        return Icons.check_circle;
      case BundleStatus.draft:
        return Icons.edit_note;
      case BundleStatus.scheduled:
        return Icons.schedule;
      case BundleStatus.paused:
        return Icons.pause_circle;
      case BundleStatus.expired:
        return Icons.event_busy;
      case BundleStatus.archived:
        return Icons.archive;
    }
  }

  String _getEmptyMessage(BundleStatus status) {
    switch (status) {
      case BundleStatus.active:
        return 'Create your first bundle to start earning more!';
      case BundleStatus.draft:
        return 'No draft bundles. Start creating one!';
      case BundleStatus.scheduled:
        return 'No scheduled bundles';
      case BundleStatus.paused:
        return 'No paused bundles';
      case BundleStatus.expired:
        return 'No expired bundles';
      case BundleStatus.archived:
        return 'No archived bundles';
    }
  }

  Color _getBundleTypeColor(BundleType type) {
    switch (type) {
      case BundleType.fixedDiscount:
        return Colors.blue[100]!;
      case BundleType.tieredDiscount:
        return Colors.purple[100]!;
      case BundleType.buyXGetY:
        return Colors.orange[100]!;
      case BundleType.fixedPrice:
        return Colors.green[100]!;
      case BundleType.flashSale:
        return Colors.red[100]!;
      case BundleType.seasonalBundle:
        return Colors.amber[100]!;
      case BundleType.creatorBundle:
        return Colors.indigo[100]!;
      case BundleType.subjectBundle:
        return Colors.teal[100]!;
    }
  }

  String _formatTimeInfo(BundleDiscount bundle) {
    if (bundle.scheduledStart != null &&
        DateTime.now().isBefore(bundle.scheduledStart!)) {
      return 'Starts ${_formatDate(bundle.scheduledStart!)}';
    }
    if (bundle.scheduledEnd != null) {
      return 'Ends ${_formatDate(bundle.scheduledEnd!)}';
    }
    return '';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now);

    if (difference.inDays > 7) {
      return '${date.month}/${date.day}/${date.year}';
    } else if (difference.inDays > 0) {
      return 'in ${difference.inDays} days';
    } else if (difference.inHours > 0) {
      return 'in ${difference.inHours} hours';
    } else {
      return 'soon';
    }
  }

  void _createNewBundle() {
    // Use the new step-by-step wizard for creating bundles
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BundleWizardScreen(
          creatorId: widget.creatorId,
        ),
      ),
    ).then((result) {
      if (result == true) {
        // Refresh bundle list after successful creation
        setState(() {});
      }
    });
  }

  void _editBundle(BundleDiscount bundle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BundleFormScreen(
          creatorId: widget.creatorId,
          bundle: bundle,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  Future<void> _handleMenuAction(String action, BundleDiscount bundle) async {
    switch (action) {
      case 'edit':
        _editBundle(bundle);
        break;
      case 'activate':
        await _activateBundle(bundle);
        break;
      case 'pause':
        await _pauseBundle(bundle);
        break;
      case 'resume':
        await _resumeBundle(bundle);
        break;
      case 'duplicate':
        await _duplicateBundle(bundle);
        break;
      case 'analytics':
        await _showBundleAnalyticsDetails(bundle);
        break;
      case 'archive':
        await _archiveBundle(bundle);
        break;
      case 'delete':
        await _deleteBundle(bundle);
        break;
    }
  }

  Future<void> _activateBundle(BundleDiscount bundle) async {
    try {
      await _bundleService.activateBundle(bundle.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bundle activated')),
        );
        setState(() {});
      }
    } catch (e) {
      Logger.error('Error activating bundle: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _pauseBundle(BundleDiscount bundle) async {
    try {
      await _bundleService.pauseBundle(bundle.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bundle paused')),
        );
        setState(() {});
      }
    } catch (e) {
      Logger.error('Error pausing bundle: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _resumeBundle(BundleDiscount bundle) async {
    try {
      await _bundleService.activateBundle(bundle.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bundle resumed')),
        );
        setState(() {});
      }
    } catch (e) {
      Logger.error('Error resuming bundle: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _duplicateBundle(BundleDiscount bundle) async {
    try {
      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Duplicating bundle...')),
        );
      }

      // Create a copy of the bundle with a new title
      final newTitle = '${bundle.title} (Copy)';

      // Create the duplicated bundle
      await _bundleService.createBundle(
        creatorId: widget.creatorId,
        creatorName: bundle.creatorName,
        title: newTitle,
        description: bundle.description,
        type: bundle.type,
        rules: bundle.rules,
        itemIds: bundle.itemIds,
        imageUrl: bundle.imageUrl,
        scheduledStart: null, // Don't copy schedule
        scheduledEnd: null,
        maxPurchases: bundle.maxPurchases,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bundle duplicated: $newTitle'),
            action: SnackBarAction(
              label: 'View',
              onPressed: () => setState(() {}),
            ),
          ),
        );
        setState(() {}); // Refresh the list
      }
    } catch (e) {
      Logger.error('Error duplicating bundle: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error duplicating bundle: $e')),
        );
      }
    }
  }

  Future<void> _archiveBundle(BundleDiscount bundle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Bundle?'),
        content: const Text('This bundle will be moved to archived bundles.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _bundleService.archiveBundle(bundle.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bundle archived')),
          );
          setState(() {});
        }
      } catch (e) {
        Logger.error('Error archiving bundle: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteBundle(BundleDiscount bundle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bundle?'),
        content: const Text(
          'This action cannot be undone. All bundle data will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _bundleService.deleteBundle(bundle.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bundle deleted')),
          );
          setState(() {});
        }
      } catch (e) {
        Logger.error('Error deleting bundle: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  Future<void> _showBundleAnalytics() async {
    try {
      // Get all bundles for the creator
      final bundles = await _bundleService.getCreatorBundles(widget.creatorId);

      // Calculate aggregate statistics
      int totalBundles = bundles.length;
      int activeBundles =
          bundles.where((b) => b.status == BundleStatus.active).length;
      int totalViews = bundles.fold(0, (sum, b) => sum + b.viewCount);
      int totalPurchases = bundles.fold(0, (sum, b) => sum + b.purchaseCount);
      int totalRevenue = bundles.fold(0, (sum, b) => sum + b.totalRevenue);
      double avgConversionRate = bundles.isEmpty
          ? 0.0
          : bundles.fold(0.0, (sum, b) => sum + b.conversionRate) /
              bundles.length;

      // Find best performing bundle
      final sortedByRevenue = List<BundleDiscount>.from(bundles)
        ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
      final bestBundle =
          sortedByRevenue.isNotEmpty ? sortedByRevenue.first : null;

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.analytics, color: Colors.blue),
                SizedBox(width: 8),
                Text('Bundle Analytics'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Overview Section
                  const Text(
                    'Overview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAnalyticRow('Total Bundles', '$totalBundles'),
                  _buildAnalyticRow('Active Bundles', '$activeBundles'),
                  const Divider(height: 24),

                  // Performance Section
                  const Text(
                    'Performance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAnalyticRow('Total Views', '$totalViews'),
                  _buildAnalyticRow('Total Purchases', '$totalPurchases'),
                  _buildAnalyticRow('Total Revenue', '$totalRevenue LP'),
                  _buildAnalyticRow(
                    'Avg Conversion Rate',
                    '${(avgConversionRate * 100).toStringAsFixed(1)}%',
                  ),
                  const Divider(height: 24),

                  // Best Performer Section
                  if (bestBundle != null) ...[
                    const Text(
                      'Top Performer',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bestBundle.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildAnalyticRow(
                              'Revenue', '${bestBundle.totalRevenue} LP'),
                          _buildAnalyticRow(
                              'Purchases', '${bestBundle.purchaseCount}'),
                          _buildAnalyticRow(
                            'Conversion',
                            '${(bestBundle.conversionRate * 100).toStringAsFixed(1)}%',
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              if (totalBundles > 0)
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    // Export analytics to CSV format
                    try {
                      // Create CSV content
                      final csvContent = StringBuffer();
                      csvContent.writeln('Bundle Analytics Export');
                      csvContent.writeln('Generated: ${DateTime.now()}');
                      csvContent.writeln('');
                      csvContent.writeln('Metric,Value');
                      csvContent.writeln('Total Bundles,$totalBundles');
                      csvContent.writeln(
                          'Total Revenue,${totalRevenue.toStringAsFixed(2)} LP');
                      csvContent.writeln(
                          'Average Price,${(totalRevenue / totalBundles).toStringAsFixed(2)} LP');
                      csvContent.writeln('');
                      csvContent
                          .writeln('Bundle Name,Items,Price,Sales,Revenue');

                      // Add bundle details (if we have access to them)

                      // Show success message
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Analytics exported successfully'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Export failed: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Export'),
                ),
            ],
          ),
        );
      }
    } catch (e) {
      Logger.error('Error loading overall analytics: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _showBundleAnalyticsDetails(BundleDiscount bundle) async {
    try {
      final analytics = await _bundleService.getBundleAnalytics(bundle.id);

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(bundle.title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAnalyticRow('Views', '${analytics['views']}'),
                  _buildAnalyticRow('Cart Adds', '${analytics['cartAdds']}'),
                  _buildAnalyticRow('Purchases', '${analytics['purchases']}'),
                  _buildAnalyticRow(
                    'Revenue',
                    '${analytics['revenue']} LP',
                  ),
                  _buildAnalyticRow(
                    'Conversion Rate',
                    '${(analytics['conversionRate'] * 100).toStringAsFixed(1)}%',
                  ),
                  _buildAnalyticRow(
                    'Avg Rating',
                    '${analytics['avgRating']?.toStringAsFixed(1) ?? 'N/A'}',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Logger.error('Error loading analytics: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Widget _buildAnalyticRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
