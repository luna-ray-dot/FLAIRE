import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/marketplace/promotional_code_service.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marketplace/marketplace_empty_states.dart';

/// Promo Codes Management Screen
///
/// Allows creators to create, manage, and track promotional codes
class PromoCodesScreen extends StatefulWidget {
  final String? creatorId;

  const PromoCodesScreen({
    super.key,
    this.creatorId,
  });

  @override
  State<PromoCodesScreen> createState() => _PromoCodesScreenState();
}

class _PromoCodesScreenState extends State<PromoCodesScreen> {
  final PromotionalCodeService _promoService = PromotionalCodeService();
  final HapticsService _haptics = HapticsService();

  List<PromoCode> _codes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCodes();
  }

  Future<void> _loadCodes() async {
    if (widget.creatorId == null) return;

    setState(() => _isLoading = true);
    try {
      final codes = await _promoService.getCreatorCodes(widget.creatorId!);
      if (mounted) {
        setState(() {
          _codes = codes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading codes: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateCodeDialog,
        backgroundColor: AppTheme.accentColor,
        icon: const Icon(Icons.add),
        label: const Text('Create Code'),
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
              color: AppTheme.accentColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.local_offer, color: AppTheme.accentColor),
          ),
          const SizedBox(width: 12),
          const Text(
            'Promo Codes',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _loadCodes,
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_codes.isEmpty) {
      return MarketplaceEmptyState(
        type: EmptyStateType.noItems,
        customTitle: 'No Promo Codes',
        customSubtitle: 'Create promotional codes to boost your sales',
        actionLabel: 'Create Code',
        onAction: _showCreateCodeDialog,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCodes,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _codes.length,
        itemBuilder: (context, index) => _buildCodeCard(_codes[index]),
      ),
    );
  }

  Widget _buildCodeCard(PromoCode code) {
    final isExpired = code.isExpired;
    final hasReachedMax = code.hasReachedMaxUses;
    final isDisabled = isExpired || hasReachedMax || !code.isActive;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDisabled
              ? [
                  Colors.grey.withValues(alpha: 0.1),
                  Colors.grey.withValues(alpha: 0.05)
                ]
              : [
                  AppTheme.accentColor.withValues(alpha: 0.1),
                  Colors.purple.withValues(alpha: 0.05),
                ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDisabled
              ? Colors.grey.withValues(alpha: 0.2)
              : AppTheme.accentColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Code display
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  code.code,
                                  style: TextStyle(
                                    color:
                                        isDisabled ? Colors.grey : Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () {
                                    _haptics.lightImpact();
                                    Clipboard.setData(
                                        ClipboardData(text: code.code));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Code copied!')),
                                    );
                                  },
                                  child: Icon(
                                    Icons.copy,
                                    size: 16,
                                    color: isDisabled
                                        ? Colors.grey
                                        : context.iconSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isExpired
                                  ? Colors.red.withValues(alpha: 0.2)
                                  : hasReachedMax
                                      ? Colors.orange.withValues(alpha: 0.2)
                                      : code.isActive
                                          ? Colors.green.withValues(alpha: 0.2)
                                          : Colors.grey.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isExpired
                                  ? 'Expired'
                                  : hasReachedMax
                                      ? 'Maxed Out'
                                      : code.isActive
                                          ? 'Active'
                                          : 'Inactive',
                              style: TextStyle(
                                color: isExpired
                                    ? Colors.red
                                    : hasReachedMax
                                        ? Colors.orange
                                        : code.isActive
                                            ? Colors.green
                                            : Colors.grey,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        code.displayValue,
                        style: TextStyle(
                          color:
                              isDisabled ? Colors.grey : AppTheme.accentColor,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Actions
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: context.iconSecondary),
                  onSelected: (value) => _handleAction(value, code),
                  itemBuilder: (context) => [
                    if (code.isActive)
                      const PopupMenuItem(
                        value: 'deactivate',
                        child: ListTile(
                          leading: Icon(Icons.pause, color: Colors.orange),
                          title: Text('Deactivate'),
                        ),
                      )
                    else
                      const PopupMenuItem(
                        value: 'activate',
                        child: ListTile(
                          leading: Icon(Icons.play_arrow, color: Colors.green),
                          title: Text('Activate'),
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'stats',
                      child: ListTile(
                        leading: Icon(Icons.analytics),
                        title: Text('View Stats'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete, color: Colors.red),
                        title: Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Stats row
          Container(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                _buildStat(Icons.people, '${code.usedCount}', 'Uses'),
                const SizedBox(width: 24),
                _buildStat(
                  Icons.all_inclusive,
                  code.maxUses?.toString() ?? '∞',
                  'Max Uses',
                ),
                const SizedBox(width: 24),
                if (code.expiresAt != null)
                  _buildStat(
                    Icons.schedule,
                    _formatDate(code.expiresAt!),
                    'Expires',
                  ),
              ],
            ),
          ),

          // Description if available
          if (code.description != null && code.description!.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                code.description!,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStat(IconData icon, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: context.iconSecondary),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Future<void> _showCreateCodeDialog() async {
    _haptics.lightImpact();

    final codeController = TextEditingController();
    final descController = TextEditingController();
    final valueController = TextEditingController(text: '10');
    final maxUsesController = TextEditingController();
    var selectedType = PromoCodeType.percentage;

    final result = await showDialog<PromoCode>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: const Row(
            children: [
              Icon(Icons.local_offer, color: AppTheme.accentColor),
              SizedBox(width: 8),
              Text('Create Promo Code'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Custom code (optional)
                TextField(
                  controller: codeController,
                  decoration: InputDecoration(
                    labelText: 'Custom Code (optional)',
                    hintText: 'Leave blank for auto-generated',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.code),
                  ),
                  textCapitalization: TextCapitalization.characters,
                ),
                const SizedBox(height: 16),

                // Discount type
                const Text('Discount Type'),
                const SizedBox(height: 8),
                SegmentedButton<PromoCodeType>(
                  segments: const [
                    ButtonSegment(
                      value: PromoCodeType.percentage,
                      label: Text('Percentage'),
                      icon: Icon(Icons.percent),
                    ),
                    ButtonSegment(
                      value: PromoCodeType.fixed,
                      label: Text('Fixed LP'),
                      icon: Icon(Icons.monetization_on),
                    ),
                  ],
                  selected: {selectedType},
                  onSelectionChanged: (Set<PromoCodeType> selection) {
                    setDialogState(() => selectedType = selection.first);
                  },
                ),
                const SizedBox(height: 16),

                // Value
                TextField(
                  controller: valueController,
                  decoration: InputDecoration(
                    labelText: selectedType == PromoCodeType.percentage
                        ? 'Discount Percentage'
                        : 'LP Amount Off',
                    suffix: Text(
                        selectedType == PromoCodeType.percentage ? '%' : 'LP'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.discount),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),

                // Max uses
                TextField(
                  controller: maxUsesController,
                  decoration: const InputDecoration(
                    labelText: 'Max Uses (optional)',
                    hintText: 'Leave blank for unlimited',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.all_inclusive),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),

                // Description
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.description),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final value = int.tryParse(valueController.text) ?? 0;
                if (value <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a valid value')),
                  );
                  return;
                }

                final code = await _promoService.createCode(
                  creatorId: widget.creatorId!,
                  type: selectedType,
                  value: value,
                  customCode: codeController.text.isNotEmpty
                      ? codeController.text
                      : null,
                  maxUses: maxUsesController.text.isNotEmpty
                      ? int.tryParse(maxUsesController.text)
                      : null,
                  description: descController.text.isNotEmpty
                      ? descController.text
                      : null,
                );

                if (code != null && context.mounted) {
                  Navigator.pop(context, code);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentColor,
              ),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      _loadCodes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Created code: ${result.code}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _handleAction(String action, PromoCode code) async {
    _haptics.lightImpact();

    switch (action) {
      case 'deactivate':
        await _promoService.deactivateCode(code.id);
        _loadCodes();
        break;
      case 'activate':
        await _promoService.reactivateCode(code.id);
        _loadCodes();
        break;
      case 'stats':
        final stats = await _promoService.getCodeStats(code.id);
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Stats for ${code.code}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.people),
                    title: Text('Total Uses: ${stats.totalUses}'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.person),
                    title: Text('Unique Users: ${stats.uniqueUsers}'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.savings),
                    title: Text(
                        'Total Discount Given: ${stats.totalDiscountGiven} LP'),
                  ),
                ],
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
        break;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Code?'),
            content: Text(
                'Delete promo code "${code.code}"? This cannot be undone.'),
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
          await _promoService.deleteCode(code.id);
          _loadCodes();
        }
        break;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = date.difference(now);

    if (diff.isNegative) return 'Expired';
    if (diff.inDays > 0) return '${diff.inDays}d';
    if (diff.inHours > 0) return '${diff.inHours}h';
    return '${diff.inMinutes}m';
  }
}
