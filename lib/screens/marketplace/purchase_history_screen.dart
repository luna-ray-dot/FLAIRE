import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../theme/app_theme.dart';

/// 🛒 Purchase History Screen
/// Shows buyer's marketplace purchases with escrow status and refund options
class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  final MarketplaceService _marketplaceService = MarketplaceService();
  String _filterStatus = 'all'; // all, held, released, refunded

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Purchases'),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          Expanded(
            child: _buildPurchasesList(userId),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('All', 'all', Icons.list),
            const SizedBox(width: 8),
            _buildFilterChip('Held', 'held', Icons.lock_clock),
            const SizedBox(width: 8),
            _buildFilterChip('Released', 'released', Icons.check_circle),
            const SizedBox(width: 8),
            _buildFilterChip('Refunded', 'refunded', Icons.money_off),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, IconData icon) {
    final isSelected = _filterStatus == value;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.grey),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterStatus = value;
        });
      },
      selectedColor: AppTheme.primaryColor,
      backgroundColor: Colors.grey[200],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.grey[700],
      ),
    );
  }

  Widget _buildPurchasesList(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _getPurchasesStream(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Error loading purchases: ${snapshot.error}',
                  style: TextStyle(color: Colors.grey[700]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        final purchases = snapshot.data?.docs ?? [];

        if (purchases.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  color: Colors.grey[400],
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  _filterStatus == 'all'
                      ? 'No purchases yet'
                      : 'No ${_filterStatus} purchases',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Browse the marketplace to find study materials',
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: purchases.length,
          itemBuilder: (context, index) {
            return _buildPurchaseCard(purchases[index], userId);
          },
        );
      },
    );
  }

  Stream<QuerySnapshot> _getPurchasesStream(String userId) {
    Query query = FirebaseFirestore.instance
        .collection('marketplace_access')
        .where('buyerId', isEqualTo: userId)
        .orderBy('purchasedAt', descending: true);

    return query.limit(100).snapshots();
  }

  Widget _buildPurchaseCard(DocumentSnapshot purchaseDoc, String userId) {
    final data = purchaseDoc.data() as Map<String, dynamic>;
    final itemId = data['itemId'] as String;
    final escrowId = data['escrowId'] as String?;
    final purchasedAt = (data['purchasedAt'] as Timestamp?)?.toDate();
    final accessType = data['accessType'] as String; // 'permanent', 'temporary'

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildItemInfo(itemId),
            if (escrowId != null) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              _buildEscrowInfo(escrowId, userId, itemId),
            ],
            const SizedBox(height: 12),
            _buildPurchaseInfo(purchasedAt, accessType),
          ],
        ),
      ),
    );
  }

  Widget _buildItemInfo(String itemId) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('marketplace_items')
          .doc(itemId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final item = snapshot.data!.data() as Map<String, dynamic>?;
        if (item == null) {
          return const Text('Item not found',
              style: TextStyle(color: Colors.grey));
        }

        return Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _getItemIcon(item['type'] as String?),
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'] ?? 'Untitled',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'By: ${item['creatorName'] ?? 'Unknown'}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  Text(
                    'Subject: ${item['subject'] ?? 'N/A'}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              '\$${(item['price'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppTheme.primaryColor,
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _getItemIcon(String? type) {
    switch (type) {
      case 'flashcards':
        return Icons.style;
      case 'notes':
        return Icons.note;
      case 'past_papers':
        return Icons.quiz;
      case 'study_guide':
        return Icons.book;
      default:
        return Icons.description;
    }
  }

  Widget _buildEscrowInfo(String escrowId, String userId, String itemId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('escrow_transactions')
          .doc(escrowId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final escrow = snapshot.data!.data() as Map<String, dynamic>?;
        if (escrow == null) {
          return const SizedBox.shrink();
        }

        final status = escrow['status'] as String;
        final reviewPeriodEnds =
            (escrow['reviewPeriodEnds'] as Timestamp?)?.toDate();
        final canRequestRefund = escrow['canRequestRefund'] as bool? ?? false;

        return Column(
          children: [
            _buildEscrowStatusBadge(status, reviewPeriodEnds),
            if (status == 'held' && canRequestRefund) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showRefundDialog(escrowId, itemId),
                      icon: const Icon(Icons.money_off),
                      label: const Text('Request Refund'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _confirmPurchase(escrowId, userId),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Confirm Purchase'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (status == 'held' && reviewPeriodEnds != null) ...[
              const SizedBox(height: 8),
              _buildCountdownTimer(reviewPeriodEnds),
            ],
          ],
        );
      },
    );
  }

  Widget _buildEscrowStatusBadge(String status, DateTime? reviewPeriodEnds) {
    Color color;
    IconData icon;
    String label;

    switch (status) {
      case 'held':
        color = Colors.orange;
        icon = Icons.lock_clock;
        label = 'FUNDS HELD';
        break;
      case 'released':
        color = Colors.green;
        icon = Icons.check_circle;
        label = 'COMPLETED';
        break;
      case 'refunded':
        color = Colors.blue;
        icon = Icons.money_off;
        label = 'REFUNDED';
        break;
      default:
        color = Colors.grey;
        icon = Icons.info;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownTimer(DateTime reviewPeriodEnds) {
    final now = DateTime.now();
    final remaining = reviewPeriodEnds.difference(now);

    if (remaining.isNegative) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          children: [
            Icon(Icons.schedule, color: Colors.green, size: 16),
            SizedBox(width: 8),
            Text(
              'Auto-release in progress...',
              style: TextStyle(color: Colors.green, fontSize: 12),
            ),
          ],
        ),
      );
    }

    final days = remaining.inDays;
    final hours = remaining.inHours % 24;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule, color: Colors.orange, size: 16),
          const SizedBox(width: 8),
          Text(
            'Auto-release in ${days}d ${hours}h',
            style: const TextStyle(color: Colors.orange, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchaseInfo(DateTime? purchasedAt, String accessType) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Text(
            purchasedAt != null
                ? 'Purchased: ${DateFormat('MMM d, y').format(purchasedAt)}'
                : 'Purchase date unknown',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accessType == 'permanent' ? Colors.green : Colors.blue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              accessType == 'permanent' ? 'PERMANENT' : 'TEMPORARY',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRefundDialog(String escrowId, String itemId) async {
    final reasonController = TextEditingController();
    final evidenceController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Request Refund'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please provide a reason for your refund request. This will be reviewed by an admin.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason *',
                  hintText: 'e.g., Content not as described',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: evidenceController,
                decoration: const InputDecoration(
                  labelText: 'Evidence (optional)',
                  hintText: 'Additional details or proof',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a reason'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            child: const Text('Submit Request'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _submitRefundRequest(
        escrowId,
        itemId,
        reasonController.text.trim(),
        evidenceController.text.trim(),
      );
    }
  }

  Future<void> _submitRefundRequest(
    String escrowId,
    String itemId,
    String reason,
    String evidence,
  ) async {
    try {
      final authProvider = context.read<AuthProvider>();
      final buyerId = authProvider.user?.id ?? '';

      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Submitting refund request...')),
        );
      }

      await _marketplaceService.requestRefund(
        escrowId: escrowId,
        buyerId: buyerId,
        reason: reason,
        evidence: evidence.isEmpty ? null : evidence,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Refund request submitted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _confirmPurchase(String escrowId, String buyerId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Purchase'),
        content: const Text(
          'Are you satisfied with this purchase? This will release the funds to the seller immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        // Show loading
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Confirming purchase...')),
          );
        }

        await _marketplaceService.confirmPurchase(escrowId, buyerId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Purchase confirmed'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Error: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}
