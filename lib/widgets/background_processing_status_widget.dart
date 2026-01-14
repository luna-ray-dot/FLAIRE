import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../config/ai_config.dart';
import '../services/adaptive_learning_service.dart';
import '../utils/logger.dart';

/// Real-time background processing status widget
///
/// Features:
/// - Shows current processing stage with progress
/// - Real-time updates via Firestore streams
/// - Resume capability for failed processes
/// - Notification of completion
/// - Works even when app was closed during processing
class BackgroundProcessingStatusWidget extends StatefulWidget {
  final String processingId;
  final VoidCallback? onComplete;
  final VoidCallback? onCancel;

  const BackgroundProcessingStatusWidget({
    super.key,
    required this.processingId,
    this.onComplete,
    this.onCancel,
  });

  @override
  State<BackgroundProcessingStatusWidget> createState() =>
      _BackgroundProcessingStatusWidgetState();
}

class _BackgroundProcessingStatusWidgetState
    extends State<BackgroundProcessingStatusWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late AdaptiveLearningService _adaptiveLearningService;
  Stream<Map<String, dynamic>>? _progressStream;

  String _currentStage = 'Loading...';
  double _progress = 0.0;
  String _status = 'inProgress';
  String _message = '';
  bool _canResume = false;
  final String _estimatedTime = '';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    // Initialize service - will be improved with proper dependency injection
    _adaptiveLearningService =
        AdaptiveLearningService(apiKey: AIConfig.claudeAPIKey);

    _initializeStatusStream();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _initializeStatusStream() {
    _progressStream = _adaptiveLearningService
        .listenToProcessingProgress(widget.processingId);

    _progressStream!.listen((progress) {
      if (mounted) {
        setState(() {
          _currentStage = progress['currentStage'] ?? 'Unknown';
          _status = progress['status'] ?? 'inProgress';
          _message = progress['message'] ?? '';
          // Calculate progress based on stage
          _progress = _calculateProgress(_currentStage);
        });

        // Check if completed
        if (_status == 'completed') {
          _animationController.stop();
          widget.onComplete?.call();

          // Show completion dialog
          _showCompletionDialog();
        } else if (_status == 'failed') {
          _animationController.stop();
          setState(() {
            _canResume = true;
          });
        }
      }
    });
  }

  double _calculateProgress(String stage) {
    final stages = [
      'documentUpload',
      'documentAnalysis',
      'courseStructureGeneration',
      'examScheduleGeneration',
      'timetableGeneration',
      'flashcardGeneration',
      'queueSetup',
      'completion',
    ];

    final stageIndex = stages.indexOf(stage);
    if (stageIndex == -1) return 0.0;

    return (stageIndex + 1) / stages.length;
  }

  String _getStageDisplayName(String stage) {
    final stageNames = {
      'documentUpload': 'Processing Document',
      'documentAnalysis': 'Analyzing Content',
      'courseStructureGeneration': 'Creating Course Structure',
      'examScheduleGeneration': 'Scheduling Exams',
      'timetableGeneration': 'Creating Study Timetable',
      'flashcardGeneration': 'Generating Flashcards',
      'queueSetup': 'Setting Up Study Queues',
      'completion': 'Finalizing',
    };

    return stageNames[stage] ?? stage;
  }

  String _getStageIcon(String stage) {
    final icons = {
      'documentUpload': '📄',
      'documentAnalysis': '🔍',
      'courseStructureGeneration': '📚',
      'examScheduleGeneration': '📅',
      'timetableGeneration': '⏰',
      'flashcardGeneration': '🃏',
      'queueSetup': '📋',
      'completion': '✅',
    };

    return icons[stage] ?? '⚙️';
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Study Material Ready!'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '🎉 Your study material has been successfully created!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 16),
            Text(
              'You can now start studying with:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• Complete course structure'),
                Text('• AI-generated flashcards'),
                Text('• Personalized study schedule'),
                Text('• Automatic exam scheduling'),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onComplete?.call();
            },
            child: const Text('Start Studying!'),
          ),
        ],
      ),
    );
  }

  Future<void> _resumeProcessing() async {
    try {
      await _adaptiveLearningService
          .resumeFailedProcessing(widget.processingId);

      setState(() {
        _canResume = false;
        _status = 'inProgress';
      });

      _animationController.repeat();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Processing resumed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to resume: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with icon and title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _status == 'failed'
                        ? colorScheme.errorContainer
                        : _status == 'completed'
                            ? colorScheme.primaryContainer
                            : colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _status == 'failed'
                        ? Icons.error
                        : _status == 'completed'
                            ? Icons.check_circle
                            : Icons.auto_awesome,
                    color: _status == 'failed'
                        ? colorScheme.onErrorContainer
                        : _status == 'completed'
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSecondaryContainer,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Creating Your Study Material',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Processing continues even when app is closed',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Current stage with animated icon
            Row(
              children: [
                Text(
                  _getStageIcon(_currentStage),
                  style: const TextStyle(fontSize: 24),
                ).animate(
                  effects: _status == 'inProgress'
                      ? [
                          const ScaleEffect(
                            duration: Duration(milliseconds: 800),
                            curve: Curves.easeInOut,
                            begin: Offset(1.0, 1.0),
                            end: Offset(1.2, 1.2),
                          ),
                          const ScaleEffect(
                            duration: Duration(milliseconds: 800),
                            delay: Duration(milliseconds: 800),
                            curve: Curves.easeInOut,
                            begin: Offset(1.2, 1.2),
                            end: Offset(1.0, 1.0),
                          ),
                        ]
                      : [],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getStageDisplayName(_currentStage),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_message.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          _message,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Progress bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progress',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${(_progress * 100).toInt()}%',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 8,
                    backgroundColor: colorScheme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _status == 'failed'
                          ? colorScheme.error
                          : colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),

            if (_estimatedTime.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _estimatedTime,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],

            // Action buttons
            if (_status == 'failed' && _canResume) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onCancel,
                      icon: const Icon(Icons.cancel),
                      label: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _resumeProcessing,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Resume Processing'),
                    ),
                  ),
                ],
              ),
            ] else if (_status == 'inProgress') ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: widget.onCancel,
                icon: const Icon(Icons.cancel),
                label: const Text('Cancel Processing'),
              ),
            ],

            // Processing continues notification
            if (_status == 'inProgress') ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Processing continues in background. You\'ll get notifications when ready!',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Screen showing all user's background processing jobs
class BackgroundProcessingListScreen extends StatefulWidget {
  final String userId;

  const BackgroundProcessingListScreen({
    super.key,
    required this.userId,
  });

  @override
  State<BackgroundProcessingListScreen> createState() =>
      _BackgroundProcessingListScreenState();
}

class _BackgroundProcessingListScreenState
    extends State<BackgroundProcessingListScreen> {
  late AdaptiveLearningService _adaptiveLearningService;
  List<Map<String, dynamic>> _processingJobs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Initialize service - will be improved with proper dependency injection
    _adaptiveLearningService =
        AdaptiveLearningService(apiKey: AIConfig.claudeAPIKey);
    _loadProcessingJobs();
  }

  Future<void> _loadProcessingJobs() async {
    try {
      final jobs =
          await _adaptiveLearningService.getUserProcessingJobs(widget.userId);

      if (mounted) {
        setState(() {
          _processingJobs = jobs;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Failed to load processing jobs: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Material Processing'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _processingJobs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 64,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Processing Jobs',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Upload a document to start creating study materials',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadProcessingJobs,
                  child: ListView.builder(
                    itemCount: _processingJobs.length,
                    padding: const EdgeInsets.all(16),
                    itemBuilder: (context, index) {
                      final job = _processingJobs[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                _getStatusColor(job['status'], context),
                            child: Icon(
                              _getStatusIcon(job['status']),
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            job['courseTitle'] ?? 'Unknown Course',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(job['currentStage'] ?? 'Unknown stage'),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: (job['progressPercentage'] ?? 0) / 100,
                                minHeight: 4,
                              ),
                            ],
                          ),
                          trailing: job['canResume'] == true
                              ? IconButton(
                                  onPressed: () => _resumeJob(job['id']),
                                  icon: const Icon(Icons.play_arrow),
                                  tooltip: 'Resume',
                                )
                              : Text(
                                  '${job['progressPercentage'] ?? 0}%',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                          onTap: () => _showJobDetails(job),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Color _getStatusColor(String status, BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'failed':
        return colorScheme.error;
      case 'cancelled':
        return Colors.grey;
      default:
        return colorScheme.primary;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle;
      case 'failed':
        return Icons.error;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.autorenew;
    }
  }

  Future<void> _resumeJob(String processingId) async {
    try {
      await _adaptiveLearningService.resumeFailedProcessing(processingId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Processing resumed successfully'),
            backgroundColor: Colors.green,
          ),
        );

        _loadProcessingJobs();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to resume: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showJobDetails(Map<String, dynamic> job) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => BackgroundProcessingStatusWidget(
        processingId: job['id'],
        onComplete: () {
          Navigator.pop(context);
          _loadProcessingJobs();
        },
        onCancel: () {
          Navigator.pop(context);
          _loadProcessingJobs();
        },
      ),
    );
  }
}
