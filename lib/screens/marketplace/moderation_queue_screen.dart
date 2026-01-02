import 'package:flutter/material.dart';
import 'dart:ui';
import '../../models/marketplace/marketplace_item.dart';
import '../../services/marketplace/content_moderation_service.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marketplace/marketplace_skeleton.dart';
import '../../widgets/marketplace/marketplace_empty_states.dart';

/// Content Moderation Queue Screen
/// 
/// Admin interface for reviewing flagged content
class ModerationQueueScreen extends StatefulWidget {
  final String moderatorId;

  const ModerationQueueScreen({
    super.key,
    required this.moderatorId,
  });

  @override
  State<ModerationQueueScreen> createState() => _ModerationQueueScreenState();
}

class _ModerationQueueScreenState extends State<ModerationQueueScreen>
    with SingleTickerProviderStateMixin {
  final ContentModerationService _moderationService = ContentModerationService();
  final HapticsService _haptics = HapticsService();

  late TabController _tabController;
  List<ModerationQueueItem> _queueItems = [];
  Map<FlagReason, int> _countsByReason = {};
  bool _isLoading = true;
  FlagReason? _filterReason;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final items = await _moderationService.getModertionQueue(
        filterReason: _filterReason,
      );
      final counts = await _moderationService.getCountsByReason();

      if (mounted) {
        setState(() {
          _queueItems = items;
          _countsByReason = counts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading queue: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildStatsHeader(),
          _buildFilterChips(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.shield, color: Colors.orange),
          ),
          const SizedBox(width: 12),
          const Text(
            'Moderation Queue',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _loadData,
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) {
            // Handle menu actions
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'stats',
              child: ListTile(
                leading: Icon(Icons.analytics),
                title: Text('My Stats'),
              ),
            ),
            const PopupMenuItem(
              value: 'history',
              child: ListTile(
                leading: Icon(Icons.history),
                title: Text('Action History'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsHeader() {
    final totalPending = _countsByReason.values.fold<int>(0, (a, b) => a + b);

    return Container(
      margin: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.orange.withValues(alpha: 0.15),
                  Colors.red.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.orange.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.pending_actions,
                    label: 'Pending',
                    value: '$totalPending',
                    color: Colors.orange,
                  ),
                ),
                Container(
                  height: 40,
                  width: 1,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.report,
                    label: 'High Priority',
                    value: '${_countsByReason[FlagReason.inappropriate] ?? 0}',
                    color: Colors.red,
                  ),
                ),
                Container(
                  height: 40,
                  width: 1,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.copyright,
                    label: 'Copyright',
                    value: '${_countsByReason[FlagReason.copyright] ?? 0}',
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _buildFilterChip(null, 'All', Icons.all_inclusive),
          ...FlagReason.values.map((reason) {
            return _buildFilterChip(
              reason,
              _getReasonLabel(reason),
              _getReasonIcon(reason),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFilterChip(FlagReason? reason, String label, IconData icon) {
    final isSelected = _filterReason == reason;
    final count = reason == null
        ? _countsByReason.values.fold<int>(0, (a, b) => a + b)
        : _countsByReason[reason] ?? 0;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : context.iconSecondary),
            const SizedBox(width: 4),
            Text(label),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    color: isSelected ? Colors.white : context.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
        onSelected: (selected) {
          _haptics.lightImpact();
          setState(() {
            _filterReason = selected ? reason : null;
          });
          _loadData();
        },
        backgroundColor: context.surfaceColor,
        selectedColor: _getReasonColor(reason ?? FlagReason.other),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : context.textPrimary,
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const MarketplaceItemListSkeleton(count: 4, showPreview: false);
    }

    if (_queueItems.isEmpty) {
      return MarketplaceEmptyState(
        type: EmptyStateType.noItems,
        customTitle: 'Queue is Empty',
        customSubtitle: 'No content pending review',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _queueItems.length,
        itemBuilder: (context, index) {
          return _buildQueueItem(_queueItems[index]);
        },
      ),
    );
  }

  Widget _buildQueueItem(ModerationQueueItem queueItem) {
    final flag = queueItem.flag;
    final item = queueItem.item;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _getReasonColor(flag.reason).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with flag info
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _getReasonColor(flag.reason).withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Icon(
                  _getReasonIcon(flag.reason),
                  color: _getReasonColor(flag.reason),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  _getReasonLabel(flag.reason),
                  style: TextStyle(
                    color: _getReasonColor(flag.reason),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatTime(flag.createdAt),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Item info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: item.type == MarketplaceItemType.deck
                            ? Colors.blue.withValues(alpha: 0.2)
                            : Colors.green.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.type == MarketplaceItemType.deck ? '📚 Deck' : '📝 Note',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${item.priceLP} LP',
                      style: TextStyle(
                        color: context.warningColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  item.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'by ${item.creatorName}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.description,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                // Flag description if provided
                if (flag.description != null && flag.description!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reporter\'s Comment:',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          flag.description!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Item stats
                Row(
                  children: [
                    _buildItemStat(Icons.lock_open, '${item.unlockCount}'),
                    const SizedBox(width: 16),
                    _buildItemStat(Icons.star, item.avgRating.toStringAsFixed(1)),
                    const SizedBox(width: 16),
                    _buildItemStat(Icons.flag, '${item.ratingCount}'),
                  ],
                ),
              ],
            ),
          ),

          // Action buttons
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _approveContent(flag),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Approve'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green,
                      side: const BorderSide(color: Colors.green),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _warnCreator(flag),
                    icon: const Icon(Icons.warning, size: 18),
                    label: const Text('Warn'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange,
                      side: const BorderSide(color: Colors.orange),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _rejectContent(flag),
                    icon: const Icon(Icons.delete, size: 18),
                    label: const Text('Remove'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemStat(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: context.iconSecondary),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(color: context.textSecondary, fontSize: 13),
        ),
      ],
    );
  }

  Future<void> _approveContent(ContentFlag flag) async {
    _haptics.mediumImpact();
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Content'),
        content: const Text('This will dismiss the flag and keep the content active.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _moderationService.approveContent(
        flagId: flag.id,
        moderatorId: widget.moderatorId,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Content approved'),
            backgroundColor: Colors.green,
          ),
        );
        _loadData();
      }
    }
  }

  Future<void> _warnCreator(ContentFlag flag) async {
    _haptics.mediumImpact();

    final controller = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Warn Creator'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('The creator will receive a warning. Please provide a message:'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Warning message...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Send Warning'),
          ),
        ],
      ),
    );

    if (confirmed == true && controller.text.isNotEmpty) {
      final success = await _moderationService.warnCreator(
        flagId: flag.id,
        moderatorId: widget.moderatorId,
        warningMessage: controller.text,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Warning sent to creator'),
            backgroundColor: Colors.orange,
          ),
        );
        _loadData();
      }
    }
  }

  Future<void> _rejectContent(ContentFlag flag) async {
    _haptics.mediumImpact();

    final controller = TextEditingController();
    var permanentBan = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning, color: Colors.red),
              SizedBox(width: 8),
              Text('Remove Content'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('This content will be removed. Please provide a reason:'),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: 'Reason for removal...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                value: permanentBan,
                onChanged: (value) {
                  setDialogState(() => permanentBan = value ?? false);
                },
                title: const Text('Permanent ban'),
                subtitle: const Text('Prevent this content from being resubmitted'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Remove'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && controller.text.isNotEmpty) {
      final success = await _moderationService.rejectContent(
        flagId: flag.id,
        moderatorId: widget.moderatorId,
        reason: controller.text,
        permanentBan: permanentBan,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Content removed'),
            backgroundColor: Colors.red,
          ),
        );
        _loadData();
      }
    }
  }

  String _getReasonLabel(FlagReason reason) {
    switch (reason) {
      case FlagReason.spam:
        return 'Spam';
      case FlagReason.inappropriate:
        return 'Inappropriate';
      case FlagReason.copyright:
        return 'Copyright';
      case FlagReason.misleading:
        return 'Misleading';
      case FlagReason.lowQuality:
        return 'Low Quality';
      case FlagReason.harassment:
        return 'Harassment';
      case FlagReason.other:
        return 'Other';
    }
  }

  IconData _getReasonIcon(FlagReason reason) {
    switch (reason) {
      case FlagReason.spam:
        return Icons.report_gmailerrorred;
      case FlagReason.inappropriate:
        return Icons.block;
      case FlagReason.copyright:
        return Icons.copyright;
      case FlagReason.misleading:
        return Icons.error_outline;
      case FlagReason.lowQuality:
        return Icons.thumb_down;
      case FlagReason.harassment:
        return Icons.sentiment_very_dissatisfied;
      case FlagReason.other:
        return Icons.help_outline;
    }
  }

  Color _getReasonColor(FlagReason reason) {
    switch (reason) {
      case FlagReason.spam:
        return Colors.grey;
      case FlagReason.inappropriate:
        return Colors.red;
      case FlagReason.copyright:
        return Colors.purple;
      case FlagReason.misleading:
        return Colors.orange;
      case FlagReason.lowQuality:
        return Colors.amber;
      case FlagReason.harassment:
        return Colors.red.shade900;
      case FlagReason.other:
        return Colors.blue;
    }
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

