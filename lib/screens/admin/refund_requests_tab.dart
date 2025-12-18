import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../theme/app_theme.dart';

/// 💰 Refund Requests Review Tab
/// Admin interface for reviewing and processing refund requests
class RefundRequestsTab extends StatefulWidget {
  final String adminId;

  const RefundRequestsTab({
    super.key,
    required this.adminId,
  });

  @override
  State<RefundRequestsTab> createState() => _RefundRequestsTabState();
}

class _RefundRequestsTabState extends State<RefundRequestsTab> {
  final MarketplaceService _marketplaceService = MarketplaceService();
  String _filterStatus = 'pending'; // pending, approved, denied, all

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        _buildFilterChips(),
        Expanded(
          child: _buildRefundsList(),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.money_off,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Refund Requests',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Review and process buyer refund requests',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildStatsCards(),
        ],
      ),
    );
  }

  Widget _buildStatsCards() {
    return StreamBuilder<QuerySnapshot>(
      stream:
          FirebaseFirestore.instance.collection('refund_requests').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final refunds = snapshot.data!.docs;
        final pending = refunds.where((r) => r['status'] == 'pending').length;
        final approved = refunds.where((r) => r['status'] == 'approved').length;
        final denied = refunds.where((r) => r['status'] == 'denied').length;

        return Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Pending',
                pending.toString(),
                Icons.pending_actions,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Approved',
                approved.toString(),
                Icons.check_circle,
                Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Denied',
                denied.toString(),
                Icons.cancel,
                Colors.red,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _buildFilterChip('Pending', 'pending', Icons.pending),
          const SizedBox(width: 8),
          _buildFilterChip('Approved', 'approved', Icons.check_circle),
          const SizedBox(width: 8),
          _buildFilterChip('Denied', 'denied', Icons.cancel),
          const SizedBox(width: 8),
          _buildFilterChip('All', 'all', Icons.list),
        ],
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
      backgroundColor: Colors.grey[800],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.grey,
      ),
    );
  }

  Widget _buildRefundsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getRefundsStream(),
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
                  'Error loading refunds: ${snapshot.error}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          );
        }

        final refunds = snapshot.data?.docs ?? [];

        if (refunds.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: Colors.green.withValues(alpha: 0.5),
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  _filterStatus == 'pending'
                      ? 'No pending refunds!'
                      : 'No refunds found',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: refunds.length,
          itemBuilder: (context, index) {
            return _buildRefundCard(refunds[index]);
          },
        );
      },
    );
  }

  Stream<QuerySnapshot> _getRefundsStream() {
    Query query = FirebaseFirestore.instance
        .collection('refund_requests')
        .orderBy('createdAt', descending: true);

    if (_filterStatus != 'all') {
      query = query.where('status', isEqualTo: _filterStatus);
    }

    return query.limit(50).snapshots();
  }

  Widget _buildRefundCard(DocumentSnapshot refundDoc) {
    final data = refundDoc.data() as Map<String, dynamic>;
    final buyerId = data['buyerId'] as String;
    final escrowId = data['escrowId'] as String;
    final reason = data['reason'] as String;
    final evidence = data['evidence'] as String?;
    final status = data['status'] as String;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final amount = (data['amount'] as num?)?.toDouble();

    return Card(
      color: const Color(0xFF1A1F38),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: _getStatusColor(status),
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildStatusBadge(status),
                const Spacer(),
                if (amount != null)
                  Text(
                    '\$${amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _buildBuyerInfo(buyerId),
            const SizedBox(height: 12),
            _buildEscrowInfo(escrowId),
            const SizedBox(height: 12),
            _buildReasonSection(reason, evidence),
            const SizedBox(height: 12),
            _buildRequestInfo(data, createdAt),
            if (status == 'pending') ...[
              const SizedBox(height: 16),
              _buildActionButtons(refundDoc.id, escrowId),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'approved':
        return Colors.green;
      case 'denied':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatusBadge(String status) {
    final color = _getStatusColor(status);
    IconData icon;
    switch (status) {
      case 'pending':
        icon = Icons.pending;
        break;
      case 'approved':
        icon = Icons.check_circle;
        break;
      case 'denied':
        icon = Icons.cancel;
        break;
      default:
        icon = Icons.info;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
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

  Widget _buildBuyerInfo(String buyerId) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(buyerId).get(),
      builder: (context, snapshot) {
        final userName =
            snapshot.data?.get('displayName') as String? ?? 'Unknown User';
        final userEmail = snapshot.data?.get('email') as String? ?? '';

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.person, color: Colors.blue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Buyer',
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      userName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (userEmail.isNotEmpty)
                      Text(
                        userEmail,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEscrowInfo(String escrowId) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('escrow_transactions')
          .doc(escrowId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        final escrow = snapshot.data!.data() as Map<String, dynamic>?;
        if (escrow == null) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('Escrow not found',
                style: TextStyle(color: Colors.white70)),
          );
        }

        final itemId = escrow['itemId'] as String?;
        final sellerId = escrow['sellerId'] as String?;

        return FutureBuilder<List<DocumentSnapshot>>(
          future: Future.wait([
            if (itemId != null)
              FirebaseFirestore.instance
                  .collection('marketplace_items')
                  .doc(itemId)
                  .get(),
            if (sellerId != null)
              FirebaseFirestore.instance
                  .collection('users')
                  .doc(sellerId)
                  .get(),
          ]),
          builder: (context, itemSnapshot) {
            final itemName =
                itemSnapshot.data != null && itemSnapshot.data!.isNotEmpty
                    ? itemSnapshot.data![0].get('title') as String? ??
                        'Unknown Item'
                    : 'Unknown Item';
            final sellerName =
                itemSnapshot.data != null && itemSnapshot.data!.length > 1
                    ? itemSnapshot.data![1].get('displayName') as String? ??
                        'Unknown Seller'
                    : 'Unknown Seller';

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Purchase Details',
                    style: TextStyle(
                      color: Colors.purple,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    itemName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.store, color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Seller: $sellerName',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReasonSection(String reason, String? evidence) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.report_problem, color: Colors.orange, size: 16),
              SizedBox(width: 8),
              Text(
                'Refund Reason',
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            reason,
            style: const TextStyle(color: Colors.white),
          ),
          if (evidence != null && evidence.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white24),
            const SizedBox(height: 8),
            const Text(
              'Evidence:',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              evidence,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRequestInfo(Map<String, dynamic> data, DateTime? createdAt) {
    final reviewedBy = data['reviewedBy'] as String?;
    final reviewedAt = (data['reviewedAt'] as Timestamp?)?.toDate();
    final adminNote = data['adminNote'] as String?;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white70, size: 16),
              const SizedBox(width: 8),
              if (createdAt != null)
                Text(
                  'Requested: ${DateFormat('MMM d, y HH:mm').format(createdAt)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
            ],
          ),
          if (reviewedBy != null && reviewedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Reviewed: ${DateFormat('MMM d, y HH:mm').format(reviewedAt)}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
          if (adminNote != null && adminNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(color: Colors.white24),
            const SizedBox(height: 8),
            const Text(
              'Admin Note:',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              adminNote,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(String requestId, String escrowId) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showProcessDialog(requestId, escrowId, true),
            icon: const Icon(Icons.check_circle),
            label: const Text('Approve Refund'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showProcessDialog(requestId, escrowId, false),
            icon: const Icon(Icons.cancel),
            label: const Text('Deny Refund'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showProcessDialog(
      String requestId, String escrowId, bool approve) async {
    final noteController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1F38),
        title: Text(
          approve ? 'Approve Refund' : 'Deny Refund',
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              approve
                  ? 'This will release funds back to the buyer and mark the transaction as refunded.'
                  : 'This will deny the refund request and release funds to the seller.',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              decoration: InputDecoration(
                labelText:
                    approve ? 'Admin Note (optional)' : 'Reason for Denial *',
                labelStyle: const TextStyle(color: Colors.white70),
                enabledBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white24),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.blue),
                ),
              ),
              style: const TextStyle(color: Colors.white),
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
            onPressed: () {
              if (!approve && noteController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a reason for denial'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: approve ? Colors.green : Colors.red,
            ),
            child: Text(approve ? 'Approve' : 'Deny'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _processRefund(requestId, escrowId, approve, noteController.text);
    }
  }

  Future<void> _processRefund(
      String requestId, String escrowId, bool approve, String note) async {
    try {
      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Processing refund...')),
        );
      }

      await _marketplaceService.processRefund(
        refundId: requestId,
        approved: approve,
        adminNote: note.isEmpty ? null : note,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(approve ? '✅ Refund approved' : '❌ Refund denied'),
            backgroundColor: approve ? Colors.green : Colors.orange,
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
