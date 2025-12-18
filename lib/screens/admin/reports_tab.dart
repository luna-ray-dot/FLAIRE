import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/moderation_service.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class ModerationReportsTab extends StatefulWidget {
  const ModerationReportsTab({Key? key}) : super(key: key);

  @override
  State<ModerationReportsTab> createState() => _ModerationReportsTabState();
}

class _ModerationReportsTabState extends State<ModerationReportsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ModerationService _moderationService = ModerationService();

  String _userReportFilter = 'all'; // all, pending, resolved
  String _contentReportFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _moderationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab bar
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppTheme.primaryColor,
            tabs: const [
              Tab(text: 'User Reports'),
              Tab(text: 'Content Reports'),
            ],
          ),
        ),

        // Tab views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildUserReportsTab(),
              _buildContentReportsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserReportsTab() {
    return Column(
      children: [
        // Filter chips
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildFilterChip(
                label: 'All',
                selected: _userReportFilter == 'all',
                onSelected: () {
                  setState(() => _userReportFilter = 'all');
                },
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Pending',
                selected: _userReportFilter == 'pending',
                onSelected: () {
                  setState(() => _userReportFilter = 'pending');
                },
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Resolved',
                selected: _userReportFilter == 'resolved',
                onSelected: () {
                  setState(() => _userReportFilter = 'resolved');
                },
              ),
            ],
          ),
        ),

        // Reports list
        Expanded(
          child: StreamBuilder<List<UserReport>>(
            stream: _moderationService.getPendingUserReports(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}'),
                );
              }

              final reports = snapshot.data ?? [];
              final filteredReports = _filterUserReports(reports);

              if (filteredReports.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No ${_userReportFilter == 'all' ? '' : _userReportFilter} reports',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredReports.length,
                itemBuilder: (context, index) {
                  return _buildUserReportCard(filteredReports[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContentReportsTab() {
    return Column(
      children: [
        // Filter chips
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildFilterChip(
                label: 'All',
                selected: _contentReportFilter == 'all',
                onSelected: () {
                  setState(() => _contentReportFilter = 'all');
                },
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Pending',
                selected: _contentReportFilter == 'pending',
                onSelected: () {
                  setState(() => _contentReportFilter = 'pending');
                },
              ),
              const SizedBox(width: 8),
              _buildFilterChip(
                label: 'Resolved',
                selected: _contentReportFilter == 'resolved',
                onSelected: () {
                  setState(() => _contentReportFilter = 'resolved');
                },
              ),
            ],
          ),
        ),

        // Reports list
        Expanded(
          child: StreamBuilder<List<ContentReport>>(
            stream: _moderationService.getPendingContentReports(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}'),
                );
              }

              final reports = snapshot.data ?? [];
              final filteredReports = _filterContentReports(reports);

              if (filteredReports.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No ${_contentReportFilter == 'all' ? '' : _contentReportFilter} reports',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredReports.length,
                itemBuilder: (context, index) {
                  return _buildContentReportCard(filteredReports[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
      checkmarkColor: AppTheme.primaryColor,
    );
  }

  Widget _buildUserReportCard(UserReport report) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        _getReasonColor(report.reason).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _formatReasonName(report.reason.name),
                    style: TextStyle(
                      color: _getReasonColor(report.reason),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        _getStatusColor(report.status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    report.status.name.toUpperCase(),
                    style: TextStyle(
                      color: _getStatusColor(report.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDate(report.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Reporter info
            Text(
              'Reporter: ${report.reporterId}',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 4),

            // Reported user info
            Text(
              'Reported User: ${report.reportedUserId}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // Description
            if (report.description != null) ...[
              Text(
                report.description!,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Evidence link
            if (report.evidence != null) ...[
              InkWell(
                onTap: () {
                  // Open evidence URL
                },
                child: Row(
                  children: [
                    Icon(Icons.attach_file,
                        size: 16, color: AppTheme.primaryColor),
                    const SizedBox(width: 4),
                    Text(
                      'View Evidence',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Admin review info
            if (report.status == ReportStatus.resolved) ...[
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.check_circle, size: 16, color: Colors.green),
                  const SizedBox(width: 4),
                  Text(
                    'Action: ${report.action?.name ?? 'None'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              if (report.adminNotes != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Notes: ${report.adminNotes}',
                  style: TextStyle(color: Colors.grey[700], fontSize: 13),
                ),
              ],
            ],

            // Action buttons (only for pending)
            if (report.status == ReportStatus.pending) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => _showReviewDialog(report),
                    child: const Text('Review'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _showQuickActionDialog(report),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                    ),
                    child: const Text('Take Action'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContentReportCard(ContentReport report) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    report.contentType.name.toUpperCase(),
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        _getReasonColor(report.reason).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _formatReasonName(report.reason.name),
                    style: TextStyle(
                      color: _getReasonColor(report.reason),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDate(report.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Content info
            Text(
              'Content ID: ${report.contentId}',
              style: const TextStyle(fontSize: 14),
            ),
            if (report.contentOwnerId != null) ...[
              const SizedBox(height: 4),
              Text(
                'Owner: ${report.contentOwnerId}',
                style: const TextStyle(fontSize: 14),
              ),
            ],
            const SizedBox(height: 8),

            // Description
            if (report.description != null) ...[
              Text(
                report.description!,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Action buttons (only for pending)
            if (report.status == ReportStatus.pending) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => _dismissContentReport(report.id),
                    child: const Text('Dismiss'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _removeContent(report),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: const Text('Remove Content'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<UserReport> _filterUserReports(List<UserReport> reports) {
    if (_userReportFilter == 'all') return reports;
    if (_userReportFilter == 'pending') {
      return reports.where((r) => r.status == ReportStatus.pending).toList();
    }
    if (_userReportFilter == 'resolved') {
      return reports.where((r) => r.status == ReportStatus.resolved).toList();
    }
    return reports;
  }

  List<ContentReport> _filterContentReports(List<ContentReport> reports) {
    if (_contentReportFilter == 'all') return reports;
    if (_contentReportFilter == 'pending') {
      return reports.where((r) => r.status == ReportStatus.pending).toList();
    }
    if (_contentReportFilter == 'resolved') {
      return reports.where((r) => r.status == ReportStatus.resolved).toList();
    }
    return reports;
  }

  Color _getReasonColor(ReportReason reason) {
    switch (reason) {
      case ReportReason.violence:
      case ReportReason.hateSpeech:
        return Colors.red;
      case ReportReason.sexualContent:
      case ReportReason.harassment:
        return Colors.orange;
      case ReportReason.spam:
      case ReportReason.scam:
        return Colors.amber;
      default:
        return Colors.blue;
    }
  }

  Color _getStatusColor(ReportStatus status) {
    switch (status) {
      case ReportStatus.pending:
        return Colors.orange;
      case ReportStatus.underReview:
        return Colors.blue;
      case ReportStatus.resolved:
        return Colors.green;
      case ReportStatus.dismissed:
        return Colors.grey;
    }
  }

  String _formatReasonName(String reason) {
    return reason
        .replaceAllMapped(
          RegExp(r'([A-Z])'),
          (match) => ' ${match.group(0)}',
        )
        .trim();
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _showReviewDialog(UserReport report) {
    showDialog(
      context: context,
      builder: (context) => _ReviewDialog(
        report: report,
        onReview: (action, notes) async {
          final authProvider =
              Provider.of<AuthProvider>(context, listen: false);
          await _moderationService.reviewUserReport(
            reportId: report.id,
            adminId: authProvider.user!.id,
            action: action,
            adminNotes: notes,
          );
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _showQuickActionDialog(UserReport report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quick Action'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.warning, color: Colors.orange),
              title: const Text('Issue Warning'),
              onTap: () async {
                Navigator.pop(context);
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                await _moderationService.reviewUserReport(
                  reportId: report.id,
                  adminId: authProvider.user!.id,
                  action: ReportAction.warning,
                  adminNotes: 'Quick action: Warning issued',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.red),
              title: const Text('Suspend User'),
              onTap: () async {
                Navigator.pop(context);
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                await _moderationService.reviewUserReport(
                  reportId: report.id,
                  adminId: authProvider.user!.id,
                  action: ReportAction.userSuspended,
                  adminNotes: 'Quick action: User suspended',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.black),
              title: const Text('Ban User'),
              onTap: () async {
                Navigator.pop(context);
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                await _moderationService.reviewUserReport(
                  reportId: report.id,
                  adminId: authProvider.user!.id,
                  action: ReportAction.userBanned,
                  adminNotes: 'Quick action: User banned',
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _dismissContentReport(String reportId) async {
    await _moderationService.dismissReport(reportId, 'content_reports');
  }

  void _removeContent(ContentReport report) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await _moderationService.reviewContentReport(
      reportId: report.id,
      adminId: authProvider.user!.id,
      action: ReportAction.contentRemoved,
      adminNotes: 'Content removed by admin',
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  final UserReport report;
  final Function(ReportAction, String?) onReview;

  const _ReviewDialog({
    required this.report,
    required this.onReview,
  });

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  ReportAction _selectedAction = ReportAction.noAction;
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Review Report'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Action:'),
            const SizedBox(height: 8),
            DropdownButton<ReportAction>(
              value: _selectedAction,
              isExpanded: true,
              items: ReportAction.values.map((action) {
                return DropdownMenuItem(
                  value: action,
                  child: Text(_formatActionName(action.name)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedAction = value!);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Admin Notes (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onReview(
              _selectedAction,
              _notesController.text.isEmpty ? null : _notesController.text,
            );
          },
          child: const Text('Submit'),
        ),
      ],
    );
  }

  String _formatActionName(String action) {
    return action
        .replaceAllMapped(
          RegExp(r'([A-Z])'),
          (match) => ' ${match.group(0)}',
        )
        .trim();
  }
}
