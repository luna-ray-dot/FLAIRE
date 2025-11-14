// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/advanced_ai_service.dart';
import '../../models/ai_models.dart';
import '../../navigation/app_router.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class LearningPathDetailScreen extends StatefulWidget {
  const LearningPathDetailScreen({
    super.key,
    required this.path,
  });
  final LearningPath path;

  @override
  State<LearningPathDetailScreen> createState() =>
      _LearningPathDetailScreenState();
}

class _LearningPathDetailScreenState extends State<LearningPathDetailScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.path.title,
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: _editPath,
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: _sharePath,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const LoadingWidget()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPathHeader(),
                    const SizedBox(height: 24),
                    _buildPathInfo(),
                    const SizedBox(height: 24),
                    _buildProgressSection(),
                    const SizedBox(height: 24),
                    _buildModulesSection(),
                    const SizedBox(height: 24),
                    _buildPathActions(),
                    const SizedBox(height: 24),
                    _buildPathHistory(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPathHeader() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _getStatusColor(widget.path.status)
                        .withValues(alpha: 0.1),
                  ),
                  child: Icon(
                    _getStatusIcon(widget.path.status),
                    color: _getStatusColor(widget.path.status),
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.path.title,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      Text(
                        widget.path.subject,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(widget.path.status)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    widget.path.status.toUpperCase(),
                    style: TextStyle(
                      color: _getStatusColor(widget.path.status),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              widget.path.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildInfoChip('${widget.path.modules.length} Modules',
                    Icons.library_books),
                const SizedBox(width: 8),
                _buildInfoChip(
                    '${widget.path.estimatedDuration} hours', Icons.schedule),
                const SizedBox(width: 8),
                _buildInfoChip(widget.path.difficulty, Icons.trending_up),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPathInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Path Information',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Subject', widget.path.subject),
            _buildInfoRow('Difficulty', widget.path.difficulty),
            _buildInfoRow(
                'Estimated Duration', '${widget.path.estimatedDuration} hours'),
            _buildInfoRow('Modules', '${widget.path.modules.length} modules'),
            _buildInfoRow('Created', _formatDateTime(widget.path.createdAt)),
            _buildInfoRow(
                'Last Updated', _formatDateTime(widget.path.updatedAt)),
            if (widget.path.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Tags',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.path.tags
                    .map(
                      (tag) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .primaryColor
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    if (widget.path.status == 'not_started') {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Completion',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  '${widget.path.progress}%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: widget.path.progress / 100,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildProgressStat(
                    'Completed', widget.path.completedModules, Colors.green),
                _buildProgressStat(
                    'In Progress', widget.path.inProgressModules, Colors.blue),
                _buildProgressStat(
                    'Remaining', widget.path.remainingModules, Colors.grey),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressStat(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildModulesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Modules',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...widget.path.modules.asMap().entries.map((entry) {
              final index = entry.key;
              final module = entry.value;
              return _buildModuleItem(index + 1, module);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleItem(int number, LearningModule module) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _getModuleStatusColor(module.status).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getModuleStatusColor(module.status).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color:
                  _getModuleStatusColor(module.status).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                number.toString(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _getModuleStatusColor(module.status),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  module.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  module.description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 14,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${module.estimatedDuration} min',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.trending_up,
                      size: 14,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      module.difficulty,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color:
                  _getModuleStatusColor(module.status).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              module.status.toUpperCase(),
              style: TextStyle(
                color: _getModuleStatusColor(module.status),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPathActions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.path.status == 'not_started') ...[
                  ElevatedButton.icon(
                    onPressed: _startPath,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start Path'),
                  ),
                ] else if (widget.path.status == 'in_progress') ...[
                  ElevatedButton.icon(
                    onPressed: _continuePath,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Continue'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pausePath,
                    icon: const Icon(Icons.pause),
                    label: const Text('Pause'),
                  ),
                ] else if (widget.path.status == 'completed') ...[
                  OutlinedButton.icon(
                    onPressed: _reviewPath,
                    icon: const Icon(Icons.rate_review),
                    label: const Text('Review'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _restartPath,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Restart'),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: _previewPath,
                  icon: const Icon(Icons.visibility),
                  label: const Text('Preview'),
                ),
                OutlinedButton.icon(
                  onPressed: _duplicatePath,
                  icon: const Icon(Icons.copy),
                  label: const Text('Duplicate'),
                ),
                OutlinedButton.icon(
                  onPressed: _deletePath,
                  icon: const Icon(Icons.delete),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPathHistory() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Path History',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildHistoryItem('Created', widget.path.createdAt, Icons.add),
            if (widget.path.startedAt != null)
              _buildHistoryItem(
                  'Started', widget.path.startedAt!, Icons.play_arrow),
            if (widget.path.pausedAt != null)
              _buildHistoryItem('Paused', widget.path.pausedAt!, Icons.pause),
            if (widget.path.completedAt != null)
              _buildHistoryItem(
                  'Completed', widget.path.completedAt!, Icons.check_circle),
            _buildHistoryItem(
                'Last Updated', widget.path.updatedAt, Icons.update),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(String action, DateTime timestamp, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Colors.grey[600],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  _formatDateTime(timestamp),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startPath() async {
    setState(() => _isLoading = true);

    try {
      final service = context.read<AdvancedAIService>();
      await service.startLearningPath(widget.path.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Learning path started!')),
        );
        Navigator.of(context).pop(true); // Return true to refresh parent
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start path: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _continuePath() async {
    // Find the first non-completed module or the first module if all are new
    LearningModule? nextModule;
    int moduleIndex = 0;

    for (int i = 0; i < widget.path.modules.length; i++) {
      if (!widget.path.modules[i].completed) {
        nextModule = widget.path.modules[i];
        moduleIndex = i;
        break;
      }
    }

    // If all modules are completed, start from the beginning
    if (nextModule == null && widget.path.modules.isNotEmpty) {
      nextModule = widget.path.modules[0];
      moduleIndex = 0;
    }

    if (nextModule != null) {
      // Navigate to the learning module screen
      Navigator.of(context).pushNamed(
        AppRouter.learningModuleRoute,
        arguments: {
          'path': widget.path,
          'module': nextModule,
          'moduleIndex': moduleIndex,
        },
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No modules available in this learning path'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _pausePath() async {
    setState(() => _isLoading = true);

    try {
      final service = context.read<AdvancedAIService>();
      await service.pauseLearningPath(widget.path.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Learning path paused')),
        );
        Navigator.of(context).pop(true); // Return true to refresh parent
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pause path: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _reviewPath() {
    Navigator.of(context).pushNamed(
      AppRouter.pathReviewRoute,
      arguments: widget.path,
    );
  }

  void _restartPath() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restart Path'),
        content: const Text(
            'Are you sure you want to restart this learning path? All progress will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final service = context.read<AdvancedAIService>();
                final navigator = Navigator.of(context);
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                await service.restartLearningPath(widget.path.id);

                if (mounted) {
                  navigator.pop();
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(content: Text('Learning path restarted!')),
                  );
                  navigator.pop(true); // Return true to refresh parent
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to restart path: $e')),
                  );
                }
              }
            },
            child: const Text('Restart'),
          ),
        ],
      ),
    );
  }

  void _previewPath() {
    Navigator.of(context).pushNamed(
      AppRouter.pathPreviewRoute,
      arguments: widget.path,
    );
  }

  void _duplicatePath() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicate Path'),
        content: const Text('Create a copy of this learning path?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final service = context.read<AdvancedAIService>();
                await service.duplicateLearningPath(widget.path.id);

                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Learning path duplicated!')),
                  );
                  Navigator.of(context)
                      .pop(true); // Return true to refresh parent
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to duplicate path: $e')),
                  );
                }
              }
            },
            child: const Text('Duplicate'),
          ),
        ],
      ),
    );
  }

  void _deletePath() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Path'),
        content: const Text(
            'Are you sure you want to delete this learning path? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final service = context.read<AdvancedAIService>();
                await service.deleteLearningPath(widget.path.id);

                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Learning path deleted!')),
                  );
                  Navigator.of(context)
                      .pop(true); // Return true to refresh parent
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete path: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _editPath() {
    Navigator.of(context).pushNamed('/edit-path', arguments: widget.path);
  }

  void _sharePath() {
    // Implement sharing functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Learning path shared!')),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'in_progress':
        return Colors.blue;
      case 'not_started':
        return Colors.grey;
      case 'paused':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Icons.check_circle;
      case 'in_progress':
        return Icons.play_circle;
      case 'not_started':
        return Icons.play_circle_outline;
      case 'paused':
        return Icons.pause_circle;
      default:
        return Icons.help_outline;
    }
  }

  Color _getModuleStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'in_progress':
        return Colors.blue;
      case 'not_started':
        return Colors.grey;
      case 'locked':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
