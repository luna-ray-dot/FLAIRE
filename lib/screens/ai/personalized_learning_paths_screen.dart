// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/advanced_ai_service.dart';
import '../../models/ai_models.dart';
import '../../navigation/app_router.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class PersonalizedLearningPathsScreen extends StatefulWidget {
  const PersonalizedLearningPathsScreen({super.key});

  @override
  State<PersonalizedLearningPathsScreen> createState() =>
      _PersonalizedLearningPathsScreenState();
}

class _PersonalizedLearningPathsScreenState
    extends State<PersonalizedLearningPathsScreen> {
  String _selectedPath = 'all';
  String _selectedLevel = 'all';

  @override
  void initState() {
    super.initState();
    _loadLearningPaths();
  }

  Future<void> _loadLearningPaths() async {
    final service = context.read<AdvancedAIService>();
    await service.getLearningPaths();
  }

  @override
  Widget build(BuildContext context) {
    // Uses onboarding gradient via Theme colorScheme directly

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Personalized Learning Paths',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadLearningPaths,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.08),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.08),
            ],
          ),
        ),
        child: Column(
          children: [
            _buildFilters(),
            Expanded(
              child: Consumer<AdvancedAIService>(
                builder: (context, service, child) {
                  if (service.isLoading) {
                    return const LoadingWidget();
                  }

                  if (service.hasError) {
                    return ErrorDisplay(
                      message: service.errorMessage ??
                          'Failed to load learning paths',
                      onRetry: _loadLearningPaths,
                    );
                  }

                  final paths = _filterPaths(service.learningPaths);

                  if (paths.isEmpty) {
                    return _buildEmptyState();
                  }

                  return RefreshIndicator(
                    onRefresh: _loadLearningPaths,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: paths.length,
                      itemBuilder: (context, index) {
                        final path = paths[index];
                        return _buildLearningPathCard(path);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedPath,
              decoration: const InputDecoration(
                labelText: 'Path Type',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Paths')),
                DropdownMenuItem(value: 'academic', child: Text('Academic')),
                DropdownMenuItem(
                    value: 'skill_based', child: Text('Skill-Based')),
                DropdownMenuItem(value: 'exam_prep', child: Text('Exam Prep')),
                DropdownMenuItem(
                    value: 'language', child: Text('Language Learning')),
                DropdownMenuItem(
                    value: 'certification', child: Text('Certification')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedPath = value ?? 'all';
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedLevel,
              decoration: const InputDecoration(
                labelText: 'Level',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Levels')),
                DropdownMenuItem(value: 'beginner', child: Text('Beginner')),
                DropdownMenuItem(
                    value: 'intermediate', child: Text('Intermediate')),
                DropdownMenuItem(value: 'advanced', child: Text('Advanced')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedLevel = value ?? 'all';
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.route_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Learning Paths Available',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'AI will analyze your learning patterns and create personalized paths for you',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _generateNewPath,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Generate New Path'),
          ),
        ],
      ),
    );
  }

  Widget _buildLearningPathCard(LearningPath path) {
    final progress = _calculatePathProgress(path);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openPath(path),
        borderRadius: BorderRadius.circular(12),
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
                      color: _getPathColor(path.type).withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      _getPathIcon(path.type),
                      size: 30,
                      color: _getPathColor(path.type),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          path.title,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          path.description,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
                      color: _getPathColor(path.type).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      path.type.toUpperCase(),
                      style: TextStyle(
                        color: _getPathColor(path.type),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Progress bar
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Progress',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      Text(
                        '${progress.toInt()}%',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: _getPathColor(path.type),
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress / 100,
                    backgroundColor: Colors.grey[300],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getPathColor(path.type),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Path stats
              Row(
                children: [
                  _buildPathStat(
                    'Modules',
                    path.modules.length.toString(),
                    Icons.library_books,
                  ),
                  const SizedBox(width: 16),
                  _buildPathStat(
                    'Completed',
                    path.modules
                        .where((module) => module.isCompleted)
                        .length
                        .toString(),
                    Icons.check_circle,
                    Colors.green,
                  ),
                  const SizedBox(width: 16),
                  _buildPathStat(
                    'Est. Time',
                    '${path.estimatedDuration} days',
                    Icons.schedule,
                    Colors.blue,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // AI insights
              if (path.aiInsights.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.purple.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.psychology,
                            size: 16,
                            color: Colors.purple[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'AI Insights:',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.purple[700],
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        path.aiInsights.toString(),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.purple[600],
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Action buttons
              Row(
                children: [
                  if (path.isActive) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _continuePath(path),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Continue'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pausePath(path),
                        icon: const Icon(Icons.pause),
                        label: const Text('Pause'),
                      ),
                    ),
                  ] else if (path.isCompleted) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _reviewPath(path),
                        icon: const Icon(Icons.rate_review),
                        label: const Text('Review'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _restartPath(path),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Restart'),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _startPath(path),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start Path'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _previewPath(path),
                        icon: const Icon(Icons.visibility),
                        label: const Text('Preview'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPathStat(String label, String value, IconData icon,
      [Color? color]) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            size: 20,
            color: color ?? Colors.grey[600],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _generateNewPath() async {
    final service = context.read<AdvancedAIService>();

    try {
      await service.generatePersonalizedPath();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('New learning path generated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate path: $e')),
        );
      }
    }
  }

  Future<void> _startPath(LearningPath path) async {
    final service = context.read<AdvancedAIService>();

    try {
      await service.startLearningPath(path.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Started ${path.title}!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start path: $e')),
        );
      }
    }
  }

  Future<void> _continuePath(LearningPath path) async {
    // Navigate to next module in the path
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Continuing learning path...')),
    );
  }

  Future<void> _pausePath(LearningPath path) async {
    final service = context.read<AdvancedAIService>();

    try {
      await service.pauseLearningPath(path.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Paused ${path.title}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pause path: $e')),
        );
      }
    }
  }

  void _reviewPath(LearningPath path) {
    Navigator.of(context).pushNamed(AppRouter.pathReviewRoute, arguments: path);
  }

  void _restartPath(LearningPath path) {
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
                await service.restartLearningPath(path.id);

                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Learning path restarted!')),
                  );
                  _loadLearningPaths(); // Refresh the paths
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

  void _previewPath(LearningPath path) {
    Navigator.of(context)
        .pushNamed(AppRouter.pathPreviewRoute, arguments: path);
  }

  void _openPath(LearningPath path) {
    Navigator.of(context).pushNamed(AppRouter.pathDetailRoute, arguments: path);
  }

  List<LearningPath> _filterPaths(List<LearningPath> paths) {
    var filteredPaths = paths;

    // Filter by path type
    if (_selectedPath != 'all') {
      filteredPaths = filteredPaths
          .where((path) => path.type.toLowerCase() == _selectedPath)
          .toList();
    }

    // Filter by level
    if (_selectedLevel != 'all') {
      filteredPaths = filteredPaths
          .where((path) => path.level.toLowerCase() == _selectedLevel)
          .toList();
    }

    // Sort by progress and creation date
    filteredPaths.sort((a, b) {
      final aProgress = _calculatePathProgress(a);
      final bProgress = _calculatePathProgress(b);

      if (aProgress != bProgress) {
        return bProgress.compareTo(aProgress);
      }
      return b.createdAt.compareTo(a.createdAt);
    });

    return filteredPaths;
  }

  double _calculatePathProgress(LearningPath path) {
    if (path.modules.isEmpty) return 0.0;

    final completedModules =
        path.modules.where((module) => module.isCompleted).length;
    return (completedModules / path.modules.length) * 100;
  }

  Color _getPathColor(String type) {
    switch (type.toLowerCase()) {
      case 'academic':
        return Colors.blue;
      case 'skill_based':
        return Colors.green;
      case 'exam_prep':
        return Colors.orange;
      case 'language':
        return Colors.purple;
      case 'certification':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getPathIcon(String type) {
    switch (type.toLowerCase()) {
      case 'academic':
        return Icons.school;
      case 'skill_based':
        return Icons.build;
      case 'exam_prep':
        return Icons.quiz;
      case 'language':
        return Icons.language;
      case 'certification':
        return Icons.workspace_premium;
      default:
        return Icons.route;
    }
  }
}
