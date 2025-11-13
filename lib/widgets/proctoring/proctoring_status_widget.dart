import 'package:flutter/material.dart';
import 'package:flaire/models/proctoring_setting.dart';
import 'package:flaire/services/proctoring_service.dart';

/// Real-time display of proctoring violations and penalties during exam
class ProctoringStatusWidget extends StatefulWidget {
  final String examId;
  final String userId;
  final bool showDetails;

  const ProctoringStatusWidget({
    super.key,
    required this.examId,
    required this.userId,
    this.showDetails = false,
  });

  @override
  State<ProctoringStatusWidget> createState() => _ProctoringStatusWidgetState();
}

class _ProctoringStatusWidgetState extends State<ProctoringStatusWidget> {
  final ProctoringService _proctoringService = ProctoringService();
  ProctoringSession? _session;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSession();
    _startPolling();
  }

  Future<void> _loadSession() async {
    try {
      final session = await _proctoringService.getSessionByExamAndUser(
        widget.examId,
        widget.userId,
      );
      if (mounted) {
        setState(() {
          _session = session;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading proctoring session: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startPolling() {
    // Poll for updates every 5 seconds
    Future.doWhile(() async {
      if (!mounted) return false;

      await Future.delayed(const Duration(seconds: 5));
      await _loadSession();

      return mounted;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingView();
    }

    if (_session == null) {
      return _buildNoSessionView();
    }

    return _buildStatusView();
  }

  Widget _buildLoadingView() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFEB1555),
            ),
          ),
          SizedBox(width: 12),
          Text(
            'Loading proctoring status...',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSessionView() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.info_outline,
            color: Colors.white70,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            'Proctoring inactive',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusView() {
    final session = _session!;
    final isCritical = session.totalPenaltyPoints >= 20;
    final statusColor = isCritical
        ? Colors.red
        : session.totalViolations > 0
            ? Colors.orange
            : Colors.green;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: statusColor.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: widget.showDetails
          ? _buildDetailedStatus(session, statusColor)
          : _buildCompactStatus(session, statusColor),
    );
  }

  Widget _buildCompactStatus(ProctoringSession session, Color statusColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          session.totalViolations == 0
              ? Icons.verified_user
              : session.totalPenaltyPoints >= 20
                  ? Icons.warning
                  : Icons.info_outline,
          color: statusColor,
          size: 18,
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Proctoring Status',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 10,
              ),
            ),
            Row(
              children: [
                Text(
                  '${session.totalViolations} violations',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (session.totalPenaltyPoints > 0) ...[
                  Text(
                    ' • ',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '-${session.totalPenaltyPoints} pts',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailedStatus(ProctoringSession session, Color statusColor) {
    // Count violations by type
    final violationCounts = <String, int>{};
    for (var event in session.events) {
      final type = event.type.toString().split('.').last;
      violationCounts[type] = (violationCounts[type] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header
        Row(
          children: [
            Icon(
              session.totalViolations == 0
                  ? Icons.verified_user
                  : session.totalPenaltyPoints >= 20
                      ? Icons.warning
                      : Icons.info_outline,
              color: statusColor,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Proctoring Status',
              style: TextStyle(
                color: statusColor,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            if (session.totalPenaltyPoints >= 20)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red, width: 1),
                ),
                child: const Text(
                  'WARNING',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Summary
        Row(
          children: [
            _buildStatItem(
              'Violations',
              '${session.totalViolations}',
              statusColor,
            ),
            const SizedBox(width: 16),
            _buildStatItem(
              'Penalty',
              '-${session.totalPenaltyPoints} pts',
              statusColor,
            ),
          ],
        ),

        // Violation breakdown
        if (violationCounts.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 12),
          Text(
            'Breakdown:',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...violationCounts.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(
                    _getViolationIcon(entry.key),
                    color: Colors.white54,
                    size: 14,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getViolationLabel(entry.key),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '×${entry.value}',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],

        // Warning message
        if (session.totalPenaltyPoints >= 20) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Approaching termination threshold (30 pts)',
                    style: TextStyle(
                      color: Colors.red.shade300,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  IconData _getViolationIcon(String type) {
    switch (type) {
      case 'multipleFacesDetected':
        return Icons.people;
      case 'noFaceDetected':
        return Icons.face_outlined;
      case 'tabSwitched':
        return Icons.tab;
      case 'lookingAway':
        return Icons.visibility_off;
      default:
        return Icons.warning_outlined;
    }
  }

  String _getViolationLabel(String type) {
    switch (type) {
      case 'multipleFacesDetected':
        return 'Multiple faces';
      case 'noFaceDetected':
        return 'No face';
      case 'tabSwitched':
        return 'Tab switch';
      case 'lookingAway':
        return 'Looking away';
      default:
        return type.replaceAll('_', ' ');
    }
  }
}
