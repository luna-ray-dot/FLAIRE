import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../services/practice_mode_service.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class PracticeHistoryScreen extends StatefulWidget {
  const PracticeHistoryScreen({super.key});

  @override
  State<PracticeHistoryScreen> createState() => _PracticeHistoryScreenState();
}

class _PracticeHistoryScreenState extends State<PracticeHistoryScreen> {
  String _selectedFilter = 'all';
  String _selectedSort = 'recent';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnhancedBattleProvider>().loadPracticeSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Practice History',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedSort = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'recent',
                child: Text('Most Recent'),
              ),
              const PopupMenuItem(
                value: 'score',
                child: Text('Best Score'),
              ),
              const PopupMenuItem(
                value: 'duration',
                child: Text('Longest Duration'),
              ),
            ],
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            _buildFilterChips(),
            Expanded(
              child: Consumer<EnhancedBattleProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final filteredSessions =
                      _filterAndSortSessions(provider.practiceSessions);

                  if (filteredSessions.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredSessions.length,
                    itemBuilder: (context, index) {
                      final session = filteredSessions[index];
                      return _buildSessionCard(session);
                    },
                  );
                },
              ),
            ),
          ],
        ),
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
            _buildFilterChip('all', 'All Sessions'),
            const SizedBox(width: 8),
            _buildFilterChip('completed', 'Completed'),
            const SizedBox(width: 8),
            _buildFilterChip('abandoned', 'Abandoned'),
            const SizedBox(width: 8),
            _buildFilterChip('perfect', 'Perfect Scores'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      selectedColor: Colors.deepPurple.withValues(alpha: 0.2),
      checkmarkColor: Colors.deepPurple,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              'No practice sessions found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start practicing to see your history here',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(PracticeSession session) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _viewSessionDetails(session),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(session.status),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getStatusText(session.status),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDate(session.startTime),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.quiz,
                    color: Colors.deepPurple,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${session.totalQuestions} questions',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  if (session.isComplete && session.result != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getScoreColor(session.result!.percentage),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${session.result!.percentage.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.timer,
                    color: Colors.grey[600],
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    session.isTimed
                        ? '${session.timeLimit} min limit'
                        : 'No time limit',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  if (session.isComplete && session.result != null) ...[
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${session.result!.correctAnswers}/${session.result!.totalQuestions} correct',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
              if (session.isComplete && session.result != null) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: session.result!.percentage / 100,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getScoreColor(session.result!.percentage),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<PracticeSession> _filterAndSortSessions(List<PracticeSession> sessions) {
    List<PracticeSession> filtered = sessions;

    // Apply filter
    switch (_selectedFilter) {
      case 'completed':
        filtered = sessions
            .where((s) => s.status == PracticeStatus.completed)
            .toList();
        break;
      case 'abandoned':
        filtered = sessions
            .where((s) => s.status == PracticeStatus.abandoned)
            .toList();
        break;
      case 'perfect':
        filtered = sessions
            .where((s) =>
                s.isComplete &&
                s.result != null &&
                s.result!.percentage == 100.0)
            .toList();
        break;
      default:
        filtered = sessions;
    }

    // Apply sorting
    switch (_selectedSort) {
      case 'recent':
        filtered.sort((a, b) => b.startTime.compareTo(a.startTime));
        break;
      case 'score':
        filtered.sort((a, b) {
          final scoreA = a.result?.percentage ?? 0.0;
          final scoreB = b.result?.percentage ?? 0.0;
          return scoreB.compareTo(scoreA);
        });
        break;
      case 'duration':
        filtered.sort((a, b) {
          final durationA = a.result?.duration ?? Duration.zero;
          final durationB = b.result?.duration ?? Duration.zero;
          return durationB.compareTo(durationA);
        });
        break;
    }

    return filtered;
  }

  Color _getStatusColor(PracticeStatus status) {
    switch (status) {
      case PracticeStatus.active:
        return Colors.orange;
      case PracticeStatus.completed:
        return Colors.green;
      case PracticeStatus.abandoned:
        return Colors.red;
    }
  }

  String _getStatusText(PracticeStatus status) {
    switch (status) {
      case PracticeStatus.active:
        return 'ACTIVE';
      case PracticeStatus.completed:
        return 'COMPLETED';
      case PracticeStatus.abandoned:
        return 'ABANDONED';
    }
  }

  Color _getScoreColor(double percentage) {
    if (percentage >= 90) return Colors.green;
    if (percentage >= 80) return Colors.lightGreen;
    if (percentage >= 70) return Colors.orange;
    if (percentage >= 60) return Colors.deepOrange;
    return Colors.red;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _viewSessionDetails(PracticeSession session) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Session Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Status', _getStatusText(session.status)),
              _buildDetailRow('Questions', '${session.totalQuestions}'),
              _buildDetailRow(
                  'Difficulty', session.difficulty.name.toUpperCase()),
              _buildDetailRow('Time Limit',
                  session.isTimed ? '${session.timeLimit} minutes' : 'None'),
              _buildDetailRow('Started', _formatFullDate(session.startTime)),
              if (session.isComplete && session.result != null) ...[
                const Divider(),
                _buildDetailRow('Score',
                    '${session.result!.percentage.toStringAsFixed(1)}%'),
                _buildDetailRow('Correct Answers',
                    '${session.result!.correctAnswers}/${session.result!.totalQuestions}'),
                _buildDetailRow(
                    'Duration', _formatDuration(session.result!.duration)),
                _buildDetailRow(
                    'Completed', _formatFullDate(session.result!.completedAt)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (session.isComplete)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _viewDetailedResults(session);
              },
              child: const Text('View Results'),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _formatFullDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  void _viewDetailedResults(PracticeSession session) {
    // Navigate to detailed results screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Opening detailed results...')),
    );
  }
}
