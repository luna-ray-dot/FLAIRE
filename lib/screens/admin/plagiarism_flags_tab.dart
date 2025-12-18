import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../theme/app_theme.dart';

/// 🚨 Plagiarism Flags Review Tab
/// Admin interface for reviewing and resolving plagiarism flags
class PlagiarismFlagsTab extends StatefulWidget {
  final String adminId;

  const PlagiarismFlagsTab({
    super.key,
    required this.adminId,
  });

  @override
  State<PlagiarismFlagsTab> createState() => _PlagiarismFlagsTabState();
}

class _PlagiarismFlagsTabState extends State<PlagiarismFlagsTab> {
  final MarketplaceService _marketplaceService = MarketplaceService();
  String _filterStatus = 'pending'; // pending, reviewed, all

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        _buildFilterChips(),
        Expanded(
          child: _buildFlagsList(),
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
                  Icons.flag,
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
                      'Plagiarism Flags',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Review and resolve suspected plagiarism',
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
          FirebaseFirestore.instance.collection('plagiarism_flags').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final flags = snapshot.data!.docs;
        final pending = flags.where((f) => f['status'] == 'pending').length;
        final reviewed = flags.where((f) => f['status'] == 'reviewed').length;

        return Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Pending Review',
                pending.toString(),
                Icons.pending_actions,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Reviewed',
                reviewed.toString(),
                Icons.check_circle,
                Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Total Flags',
                flags.length.toString(),
                Icons.flag,
                Colors.blue,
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
          _buildFilterChip('Reviewed', 'reviewed', Icons.check_circle),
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

  Widget _buildFlagsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getFlagsStream(),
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
                  'Error loading flags: ${snapshot.error}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          );
        }

        final flags = snapshot.data?.docs ?? [];

        if (flags.isEmpty) {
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
                      ? 'No pending flags!'
                      : 'No flags found',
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
          itemCount: flags.length,
          itemBuilder: (context, index) {
            return _buildFlagCard(flags[index]);
          },
        );
      },
    );
  }

  Stream<QuerySnapshot> _getFlagsStream() {
    Query query = FirebaseFirestore.instance
        .collection('plagiarism_flags')
        .orderBy('createdAt', descending: true);

    if (_filterStatus != 'all') {
      query = query.where('status', isEqualTo: _filterStatus);
    }

    return query.limit(50).snapshots();
  }

  Widget _buildFlagCard(DocumentSnapshot flagDoc) {
    final data = flagDoc.data() as Map<String, dynamic>;
    final suspectedItemId = data['suspectedItemId'] as String;
    final originalItemId = data['originalItemId'] as String;
    final similarityScore = (data['similarityScore'] as num).toDouble();
    final status = data['status'] as String;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    return Card(
      color: const Color(0xFF1A1F38),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: status == 'pending' ? Colors.orange : Colors.green,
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
                _buildSimilarityBadge(similarityScore),
                const Spacer(),
                _buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 16),
            _buildItemComparison(suspectedItemId, originalItemId),
            const SizedBox(height: 16),
            _buildFlagInfo(data, createdAt),
            if (status == 'pending') ...[
              const SizedBox(height: 16),
              _buildActionButtons(flagDoc.id, suspectedItemId, originalItemId),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSimilarityBadge(double similarity) {
    final percentage = (similarity * 100).toStringAsFixed(0);
    Color color;
    if (similarity > 0.95) {
      color = Colors.red;
    } else if (similarity > 0.85) {
      color = Colors.orange;
    } else {
      color = Colors.yellow;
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
          Icon(Icons.warning, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            '$percentage% Similar',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = status == 'pending' ? Colors.orange : Colors.green;
    final icon = status == 'pending' ? Icons.pending : Icons.check_circle;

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

  Widget _buildItemComparison(String suspectedId, String originalId) {
    return Row(
      children: [
        Expanded(
            child: _buildItemPreview(suspectedId, 'Suspected', Colors.red)),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.compare_arrows, color: Colors.white70),
        ),
        Expanded(child: _buildItemPreview(originalId, 'Original', Colors.blue)),
      ],
    );
  }

  Widget _buildItemPreview(String itemId, String label, Color color) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('marketplace_items')
          .doc(itemId)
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

        final item = snapshot.data!.data() as Map<String, dynamic>?;
        if (item == null) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('Item not found',
                style: TextStyle(color: Colors.white70)),
          );
        }

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item['title'] ?? 'Untitled',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'By: ${item['creatorName'] ?? 'Unknown'}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                'Subject: ${item['subject'] ?? 'N/A'}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFlagInfo(Map<String, dynamic> data, DateTime? createdAt) {
    final method = data['detectionMethod'] as String? ?? 'unknown';
    final reviewerNote = data['reviewerNote'] as String?;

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
              Text(
                'Detection: $method',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const Spacer(),
              if (createdAt != null)
                Text(
                  DateFormat('MMM d, y').format(createdAt),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
            ],
          ),
          if (reviewerNote != null) ...[
            const SizedBox(height: 8),
            const Divider(color: Colors.white24),
            const SizedBox(height: 8),
            const Text(
              'Review Note:',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              reviewerNote,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(
      String flagId, String suspectedId, String originalId) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showReviewDialog(flagId, 'no_action'),
            icon: const Icon(Icons.check),
            label: const Text('No Action'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showReviewDialog(flagId, 'remove_suspected'),
            icon: const Icon(Icons.delete),
            label: const Text('Remove Suspected'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _showReviewDialog(flagId, 'remove_original'),
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Remove Original'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showReviewDialog(String flagId, String action) async {
    final noteController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1F38),
        title:
            const Text('Confirm Action', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getActionDescription(action),
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Review Note (optional)',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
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
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _processReview(flagId, action, noteController.text);
    }
  }

  String _getActionDescription(String action) {
    switch (action) {
      case 'no_action':
        return 'Mark as false positive. Both items will remain published.';
      case 'remove_suspected':
        return 'Remove the suspected item. The original item will remain published.';
      case 'remove_original':
        return 'Remove the original item. The suspected item will be published.';
      default:
        return 'Unknown action';
    }
  }

  Future<void> _processReview(String flagId, String action, String note) async {
    try {
      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Processing review...')),
        );
      }

      await _marketplaceService.reviewPlagiarismFlag(
        flagId: flagId,
        action: action,
        reviewerId: widget.adminId,
        note: note.isEmpty ? null : note,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Flag reviewed: ${action.replaceAll('_', ' ')}'),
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
