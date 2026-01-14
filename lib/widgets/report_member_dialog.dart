import 'package:flutter/material.dart';
import '../models/member_report.dart';
import '../services/member_report_service.dart';
import '../utils/error_handler.dart';
import '../utils/logger.dart';

/// 🚀 ENTERPRISE P0: Report Member Dialog
/// Comprehensive UI for reporting abusive members
///
/// Features:
/// - Reason selection with descriptions
/// - Detailed explanation input
/// - Anonymous reporting option
/// - Evidence attachment support (future)
/// - Clear submission confirmation

class ReportMemberDialog extends StatefulWidget {
  final String groupId;
  final String reportedUserId;
  final String reportedUserName;
  final String reporterUserId;
  final String reporterUserName;

  const ReportMemberDialog({
    super.key,
    required this.groupId,
    required this.reportedUserId,
    required this.reportedUserName,
    required this.reporterUserId,
    required this.reporterUserName,
  });

  @override
  State<ReportMemberDialog> createState() => _ReportMemberDialogState();
}

class _ReportMemberDialogState extends State<ReportMemberDialog> {
  final MemberReportService _reportService = MemberReportService();
  final TextEditingController _detailsController = TextEditingController();

  ReportReason? _selectedReason;
  bool _isAnonymous = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.report, color: Colors.red),
          SizedBox(width: 8),
          Expanded(child: Text('Report Member')),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Member being reported
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Reporting:',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          Text(
                            widget.reportedUserName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Warning message
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange, width: 1),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'False reports may result in action against your account. Please provide accurate information.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Reason selection
              const Text(
                'Select a reason *',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              ...ReportReason.values.map(_buildReasonTile),
              const SizedBox(height: 16),

              // Details input
              const Text(
                'Additional details *',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _detailsController,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText:
                      'Please provide specific details about the issue...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 16),

              // Anonymous option
              CheckboxListTile(
                value: _isAnonymous,
                onChanged: (value) {
                  setState(() {
                    _isAnonymous = value ?? false;
                  });
                },
                title: const Text(
                  'Report anonymously',
                  style: TextStyle(fontSize: 14),
                ),
                subtitle: const Text(
                  'Your identity will not be shared with the reported member',
                  style: TextStyle(fontSize: 12),
                ),
                dense: true,
                contentPadding: EdgeInsets.zero,
              ),

              const SizedBox(height: 8),

              // Submit info
              if (_selectedReason != null && _detailsController.text.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          color: Colors.green, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your report will be reviewed by group admins within 24-48 hours.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _canSubmit && !_isSubmitting ? _submitReport : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Submit Report'),
        ),
      ],
    );
  }

  Widget _buildReasonTile(ReportReason reason) {
    final isSelected = _selectedReason == reason;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(
          color: isSelected ? Colors.red : Colors.grey.shade300,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
        color: isSelected ? Colors.red.withValues(alpha: 0.05) : Colors.white,
      ),
      child: RadioListTile<ReportReason>(
        value: reason,
        groupValue: _selectedReason,
        onChanged: (value) {
          setState(() {
            _selectedReason = value;
          });
        },
        title: Row(
          children: [
            Text(reason.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                reason.displayName,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(left: 26, top: 4),
          child: Text(
            reason.description,
            style: const TextStyle(fontSize: 12),
          ),
        ),
        dense: true,
      ),
    );
  }

  bool get _canSubmit {
    return _selectedReason != null &&
        _detailsController.text.trim().isNotEmpty &&
        !_isSubmitting;
  }

  Future<void> _submitReport() async {
    if (!_canSubmit) return;

    setState(() => _isSubmitting = true);

    try {
      final reportId = await _reportService.submitReport(
        groupId: widget.groupId,
        reportedUserId: widget.reportedUserId,
        reportedUserName: widget.reportedUserName,
        reporterUserId: widget.reporterUserId,
        reporterUserName: widget.reporterUserName,
        reason: _selectedReason!,
        details: _detailsController.text.trim(),
        isAnonymous: _isAnonymous,
      );

      Logger.info('Report submitted successfully: $reportId');

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success

        // Show success dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Report Submitted'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thank you for helping keep our community safe.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text('What happens next:'),
                const SizedBox(height: 8),
                _buildNextStepItem('📋 Admins will review your report'),
                _buildNextStepItem(
                    '🔍 They may investigate the reported behavior'),
                _buildNextStepItem('⚖️ Appropriate action will be taken'),
                _buildNextStepItem('📧 You may be notified of the outcome'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Report ID: ...\nReview time: 24-48 hours',
                    style: TextStyle(fontSize: 11, color: Colors.blue),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      Logger.error('Error submitting report: $e');

      if (mounted) {
        setState(() => _isSubmitting = false);

        ErrorHandler.show(
          context: context,
          error: e,
          onRetry: _submitReport,
        );
      }
    }
  }

  Widget _buildNextStepItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('  • ', style: TextStyle(fontSize: 14)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

/// Helper function to show the report dialog
Future<bool?> showReportMemberDialog({
  required BuildContext context,
  required String groupId,
  required String reportedUserId,
  required String reportedUserName,
  required String reporterUserId,
  required String reporterUserName,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => ReportMemberDialog(
      groupId: groupId,
      reportedUserId: reportedUserId,
      reportedUserName: reportedUserName,
      reporterUserId: reporterUserId,
      reporterUserName: reporterUserName,
    ),
  );
}
