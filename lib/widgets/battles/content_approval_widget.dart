import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/enhanced_battle.dart';
import '../../services/battle_service.dart';
import '../../services/auth_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Widget for displaying uploaded content and collecting player approvals
/// before Claude AI generates questions for the battle.
///
/// This implements the critical content approval workflow:
/// 1. Content uploaded → display preview to all players
/// 2. Each player reviews and clicks "Approve"
/// 3. When all approved → send to Claude for question generation
/// 4. Questions ready → battle can start
class ContentApprovalWidget extends StatefulWidget {
  final String battleId;
  final EnhancedBattle battle;

  const ContentApprovalWidget({
    super.key,
    required this.battleId,
    required this.battle,
  });

  @override
  State<ContentApprovalWidget> createState() => _ContentApprovalWidgetState();
}

class _ContentApprovalWidgetState extends State<ContentApprovalWidget>
    with SingleTickerProviderStateMixin {
  final BattleService _battleService = BattleService();
  final AuthService _authService = AuthService();
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isApproving = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _authService.currentUser?.uid;
    if (currentUserId == null) return const SizedBox.shrink();

    // If no content uploaded yet, show upload prompt
    if (widget.battle.contentStatus == BattleContentStatus.noContent) {
      return _buildNoContentState();
    }

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.deepPurple.withValues(alpha: 0.1),
            Colors.blue.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with status
              _buildHeader(),

              // Content preview
              if (widget.battle.contentStatus != BattleContentStatus.noContent)
                _buildContentPreview(),

              // Approval status section
              if (widget.battle.contentStatus == BattleContentStatus.pending ||
                  widget.battle.contentStatus == BattleContentStatus.uploaded)
                _buildApprovalSection(currentUserId),

              // Generation progress
              if (widget.battle.contentStatus == BattleContentStatus.generating)
                _buildGeneratingState(),

              // Ready state
              if (widget.battle.contentStatus == BattleContentStatus.ready)
                _buildReadyState(),

              // Failed state
              if (widget.battle.contentStatus == BattleContentStatus.failed)
                _buildFailedState(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoContentState() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.deepPurple.withValues(alpha: 0.1),
            Colors.blue.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.upload_file,
            size: 48,
            color: Colors.white.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'Waiting for Content Upload',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'The battle creator needs to upload study material\nbefore questions can be generated.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final status = widget.battle.contentStatus;
    final statusColor = _getStatusColor(status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            status.icon,
            color: statusColor,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.displayName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                if (_getStatusDescription(status) != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _getStatusDescription(status)!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (status == BattleContentStatus.generating ||
              status == BattleContentStatus.uploading)
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContentPreview() {
    final contentType = widget.battle.uploadedContentType ?? '';
    final contentName =
        widget.battle.uploadedContentFileName ?? 'Uploaded Content';
    final contentUrl = widget.battle.uploadedContentUrl;
    final contentText = widget.battle.uploadedContentText;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getContentTypeIcon(contentType),
                size: 20,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  contentName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Content preview based on type
          if (contentType.startsWith('image/') && contentUrl != null)
            _buildImagePreview(contentUrl)
          else if (contentText != null && contentText.isNotEmpty)
            _buildTextPreview(contentText)
          else if (contentUrl != null)
            _buildFilePreview(contentUrl, contentType),
        ],
      ),
    );
  }

  Widget _buildImagePreview(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: url,
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          height: 200,
          color: Colors.white.withValues(alpha: 0.05),
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (context, url, error) => Container(
          height: 200,
          color: Colors.white.withValues(alpha: 0.05),
          child: const Center(child: Icon(Icons.error)),
        ),
      ),
    );
  }

  Widget _buildTextPreview(String text) {
    final displayText =
        text.length > 500 ? '${text.substring(0, 500)}...' : text;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      constraints: const BoxConstraints(maxHeight: 200),
      child: SingleChildScrollView(
        child: Text(
          displayText,
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.8),
            height: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildFilePreview(String url, String type) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _getContentTypeIcon(type),
            size: 48,
            color: Colors.white.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'File uploaded successfully',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalSection(String currentUserId) {
    final participants = widget.battle.participants;
    final approvals = widget.battle.contentApprovals;
    final approvedCount = approvals.values.where((v) => v).length;
    final totalCount = participants.length;
    final currentUserApproved = approvals[currentUserId] ?? false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Progress header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Team Approval',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              Text(
                '$approvedCount/$totalCount approved',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: approvedCount == totalCount
                      ? Colors.green
                      : Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: totalCount > 0 ? approvedCount / totalCount : 0,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(
                approvedCount == totalCount ? Colors.green : Colors.orange,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 16),

          // Player list
          ...participants.map((participant) {
            final userId = participant.userId;
            final approved = approvals[userId] ?? false;
            final isCurrentUser = userId == currentUserId;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    approved
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color:
                        approved ? Colors.green : Colors.white.withValues(alpha: 0.3),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      participant.username + (isCurrentUser ? ' (You)' : ''),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isCurrentUser ? FontWeight.w600 : FontWeight.w400,
                        color:
                            Colors.white.withValues(alpha: isCurrentUser ? 0.9 : 0.7),
                      ),
                    ),
                  ),
                  if (approved)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Approved',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade300,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),

          // Approve button
          if (!currentUserApproved)
            ScaleTransition(
              scale: _pulseAnimation,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isApproving ? null : _approveContent,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                  ),
                  child: _isApproving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.check_circle, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Approve Content',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.green.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'You approved this content',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade300,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGeneratingState() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: Icon(
              Icons.auto_awesome,
              size: 48,
              color: Colors.purple.shade300,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Generating Questions with Claude AI',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Claude Sonnet 4 is analyzing the content\nand creating intelligent questions...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.green.withValues(alpha: 0.2),
            Colors.teal.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.play_circle_fill,
            size: 48,
            color: Colors.green.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'Questions Ready! 🎉',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.battle.questions.length} questions generated\nBattle can now start!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFailedState() {
    final error =
        widget.battle.contentGenerationError ?? 'Unknown error occurred';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline,
            size: 48,
            color: Colors.red.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'Generation Failed',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _retryGeneration,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry Generation'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              side: BorderSide(color: Colors.orange.withValues(alpha: 0.5)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _approveContent() async {
    final currentUserId = _authService.currentUser?.uid;
    if (currentUserId == null) return;

    setState(() => _isApproving = true);

    try {
      await _battleService.approveContent(widget.battleId, currentUserId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Content approved successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Error approving content: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isApproving = false);
      }
    }
  }

  Future<void> _retryGeneration() async {
    try {
      // Reset status to approved to trigger regeneration
      await FirebaseFirestore.instance
          .collection('battles')
          .doc(widget.battleId)
          .update({
        'contentStatus': BattleContentStatus.approved.name,
        'contentGenerationError': null,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Retrying question generation...'),
            backgroundColor: Colors.blue,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error retrying: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Color _getStatusColor(BattleContentStatus status) {
    switch (status) {
      case BattleContentStatus.noContent:
        return Colors.grey;
      case BattleContentStatus.uploading:
        return Colors.blue;
      case BattleContentStatus.uploaded:
        return Colors.teal;
      case BattleContentStatus.pending:
        return Colors.orange;
      case BattleContentStatus.approved:
        return Colors.green;
      case BattleContentStatus.generating:
        return Colors.purple;
      case BattleContentStatus.ready:
        return Colors.green;
      case BattleContentStatus.failed:
        return Colors.red;
    }
  }

  String? _getStatusDescription(BattleContentStatus status) {
    switch (status) {
      case BattleContentStatus.uploading:
        return 'Uploading content to server...';
      case BattleContentStatus.uploaded:
        return 'Content uploaded, waiting for team approval';
      case BattleContentStatus.pending:
        return 'Waiting for all team members to approve';
      case BattleContentStatus.approved:
        return 'All approved, preparing to generate questions';
      case BattleContentStatus.generating:
        return 'Claude AI is creating questions from content';
      case BattleContentStatus.ready:
        return 'Questions generated, ready to battle!';
      case BattleContentStatus.failed:
        return 'Question generation encountered an error';
      default:
        return null;
    }
  }

  IconData _getContentTypeIcon(String type) {
    if (type.startsWith('image/')) {
      return Icons.image;
    } else if (type.startsWith('application/pdf')) {
      return Icons.picture_as_pdf;
    } else if (type.startsWith('text/')) {
      return Icons.text_snippet;
    } else {
      return Icons.insert_drive_file;
    }
  }
}
