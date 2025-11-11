import 'package:flutter/material.dart';
import '../../models/group_poll.dart';
import '../../services/group_poll_service.dart';
import '../../config/responsive_typography.dart';
import 'package:intl/intl.dart';

/// Widget to display a poll with voting interface
class PollCard extends StatefulWidget {
  final GroupPoll poll;
  final String currentUserId;
  final String currentUserName;
  final String groupId;
  final bool isAdmin;
  final VoidCallback? onPollUpdated;

  const PollCard({
    super.key,
    required this.poll,
    required this.currentUserId,
    required this.currentUserName,
    required this.groupId,
    this.isAdmin = false,
    this.onPollUpdated,
  });

  @override
  State<PollCard> createState() => _PollCardState();
}

class _PollCardState extends State<PollCard> {
  final GroupPollService _pollService = GroupPollService();
  Set<String> _selectedOptions = {};
  PollVote? _userVote;
  bool _isLoading = false;
  bool _hasVoted = false;

  @override
  void initState() {
    super.initState();
    _loadUserVote();
  }

  Future<void> _loadUserVote() async {
    final vote = await _pollService.getUserVote(
      groupId: widget.groupId,
      pollId: widget.poll.id,
      userId: widget.currentUserId,
    );

    if (mounted) {
      setState(() {
        _userVote = vote;
        _hasVoted = vote != null;
        if (vote != null) {
          _selectedOptions = vote.optionIds.toSet();
        }
      });
    }
  }

  Future<void> _submitVote() async {
    if (_selectedOptions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one option')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _pollService.vote(
        groupId: widget.groupId,
        pollId: widget.poll.id,
        userId: widget.currentUserId,
        userName: widget.currentUserName,
        optionIds: _selectedOptions.toList(),
      );

      if (mounted) {
        setState(() {
          _hasVoted = true;
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vote submitted!'),
            backgroundColor: Colors.green,
          ),
        );

        widget.onPollUpdated?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _changeVote() async {
    setState(() {
      _hasVoted = false;
      _selectedOptions = {};
    });
  }

  Future<void> _closePoll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Close Poll'),
        content: const Text('Close this poll and prevent further voting?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Close Poll'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _pollService.closePoll(
        groupId: widget.groupId,
        pollId: widget.poll.id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Poll closed'),
            backgroundColor: Colors.green,
          ),
        );

        widget.onPollUpdated?.call();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = widget.poll.results;
    final showResults = _hasVoted || !widget.poll.isActive;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.poll,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.poll.question,
                        style: ResponsiveTypography.title1(context).copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'by ${widget.poll.createdByName} • ${_formatDate(widget.poll.createdAt)}',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.isAdmin && widget.poll.isActive)
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'close',
                        child: Text('Close Poll'),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'close') _closePoll();
                    },
                  ),
              ],
            ),

            // Poll status
            if (!widget.poll.isActive) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.poll.isClosed
                      ? Colors.grey[300]
                      : Colors.orange[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  widget.poll.isClosed ? 'Closed' : 'Expired',
                  style: ResponsiveTypography.caption2(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: widget.poll.isClosed
                        ? Colors.grey[700]
                        : Colors.orange[900],
                  ),
                ),
              ),
            ],

            if (widget.poll.expiresAt != null && widget.poll.isActive) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Expires ${_formatDate(widget.poll.expiresAt!)}',
                    style: ResponsiveTypography.caption2(context).copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 16),

            // Options
            if (showResults) ...[
              // Show results
              ...results.map((result) => _buildResultBar(result)),
              const SizedBox(height: 8),
              Text(
                '${widget.poll.totalVotes} ${widget.poll.totalVotes == 1 ? 'vote' : 'votes'}',
                style: ResponsiveTypography.caption1(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ] else ...[
              // Show voting interface
              ...widget.poll.options.asMap().entries.map((entry) {
                final option = entry.value;
                final isSelected = _selectedOptions.contains(option.id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (widget.poll.allowMultipleVotes) {
                          if (isSelected) {
                            _selectedOptions.remove(option.id);
                          } else {
                            _selectedOptions.add(option.id);
                          }
                        } else {
                          _selectedOptions = {option.id};
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context)
                                  .colorScheme
                                  .outline
                                  .withValues(alpha: 0.3),
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        color: isSelected
                            ? Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.1)
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.poll.allowMultipleVotes
                                ? (isSelected
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank)
                                : (isSelected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked),
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              option.text,
                              style:
                                  ResponsiveTypography.body1(context).copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              // Vote button
              const SizedBox(height: 8),
              if (_hasVoted)
                TextButton.icon(
                  onPressed: _changeVote,
                  icon: const Icon(Icons.edit),
                  label: const Text('Change Vote'),
                )
              else
                ElevatedButton(
                  onPressed: _isLoading ? null : _submitVote,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Submit Vote'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultBar(PollResult result) {
    final isWinner = widget.poll.winners.any((w) => w.id == result.optionId);
    final userVoted = _userVote?.optionIds.contains(result.optionId) ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  result.optionText,
                  style: ResponsiveTypography.body1(context).copyWith(
                    fontWeight: isWinner ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${result.percentage.toStringAsFixed(1)}%',
                style: ResponsiveTypography.label1(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              if (userVoted) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.check_circle,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Stack(
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              FractionallySizedBox(
                widthFactor: result.percentage / 100,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: isWinner
                        ? Colors.green
                        : Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${result.votes} ${result.votes == 1 ? 'vote' : 'votes'}',
            style: ResponsiveTypography.caption2(context).copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'today at ${DateFormat('HH:mm').format(date)}';
    } else if (difference.inDays == 1) {
      return 'yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return DateFormat('MMM d').format(date);
    }
  }
}
