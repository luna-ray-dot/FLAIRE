import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../utils/logger.dart';
import '../../widgets/animated_progress_indicator.dart';

/// Screen that shows real-time document processing progress
/// with detailed phase breakdown and notifications
class DocumentProcessingScreen extends StatefulWidget {
  final String documentId;
  final String fileName;
  final VoidCallback? onComplete;

  const DocumentProcessingScreen({
    super.key,
    required this.documentId,
    required this.fileName,
    this.onComplete,
  });

  @override
  State<DocumentProcessingScreen> createState() =>
      _DocumentProcessingScreenState();
}

class _DocumentProcessingScreenState extends State<DocumentProcessingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  StreamSubscription<DocumentSnapshot>? _subscription;

  // Processing state
  String _status = 'pending';
  double _progress = 0;
  int _totalChunks = 0;
  int _processedChunks = 0;
  String _currentPhase = 'Initializing...';
  List<String> _extractedTopics = [];
  int _flashcardCount = 0;
  String? _error;
  bool _notificationSent = false;

  // Phase definitions
  static const List<ProcessingPhase> _phases = [
    ProcessingPhase(
      name: 'Uploading',
      description: 'Uploading document to cloud storage',
      icon: Icons.cloud_upload,
      progressRange: [0, 10],
    ),
    ProcessingPhase(
      name: 'Extracting Text',
      description: 'Extracting text content from document',
      icon: Icons.text_snippet,
      progressRange: [10, 30],
    ),
    ProcessingPhase(
      name: 'Chunking',
      description: 'Splitting document into processable chunks',
      icon: Icons.grid_view,
      progressRange: [30, 40],
    ),
    ProcessingPhase(
      name: 'AI Analysis',
      description: 'Analyzing content with AI',
      icon: Icons.psychology,
      progressRange: [40, 80],
    ),
    ProcessingPhase(
      name: 'Generating Flashcards',
      description: 'Creating flashcards from extracted content',
      icon: Icons.style,
      progressRange: [80, 95],
    ),
    ProcessingPhase(
      name: 'Finalizing',
      description: 'Saving results and preparing your study materials',
      icon: Icons.check_circle,
      progressRange: [95, 100],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _startListening();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _subscription?.cancel();
    super.dispose();
  }

  void _startListening() {
    _subscription = FirebaseFirestore.instance
        .collection('documents')
        .doc(widget.documentId)
        .snapshots()
        .listen(_handleUpdate, onError: _handleError);
  }

  void _handleUpdate(DocumentSnapshot snapshot) {
    if (!snapshot.exists) return;

    final data = snapshot.data() as Map<String, dynamic>;

    setState(() {
      _status = data['processingStatus'] as String? ?? 'pending';
      _progress = (data['processingProgress'] as num?)?.toDouble() ?? 0;
      _totalChunks = data['totalChunks'] as int? ?? 0;
      _processedChunks = data['processedChunks'] as int? ?? 0;
      _extractedTopics = List<String>.from(data['extractedTopics'] ?? []);
      _flashcardCount = data['generatedCardCount'] as int? ?? 0;
      _error = data['processingError'] as String?;
      _currentPhase = _getPhaseDescription(_progress);
    });

    // Handle completion
    if (_status == 'completed' && !_notificationSent) {
      _notificationSent = true;
      _showCompletionNotification();
      widget.onComplete?.call();
    }

    // Handle failure
    if (_status == 'failed' && !_notificationSent) {
      _notificationSent = true;
      _showFailureNotification();
    }
  }

  void _handleError(dynamic error) {
    Logger.error('Error listening to document progress: $error');
    setState(() {
      _error = error.toString();
      _status = 'failed';
    });
  }

  String _getPhaseDescription(double progress) {
    for (final phase in _phases) {
      if (progress >= phase.progressRange[0] &&
          progress < phase.progressRange[1]) {
        return phase.description;
      }
    }
    return 'Processing...';
  }

  ProcessingPhase _getCurrentPhase(double progress) {
    for (final phase in _phases) {
      if (progress >= phase.progressRange[0] &&
          progress < phase.progressRange[1]) {
        return phase;
      }
    }
    return _phases.last;
  }

  Future<void> _showCompletionNotification() async {
    try {
      final FlutterLocalNotificationsPlugin notifications =
          FlutterLocalNotificationsPlugin();

      await notifications.show(
        widget.documentId.hashCode,
        '📄 Document Ready!',
        '"${widget.fileName}" has been processed. ${_extractedTopics.length} topics and $_flashcardCount flashcards created!',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'document_processing',
            'Document Processing',
            channelDescription: 'Notifications for document processing status',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      Logger.error('Error showing notification: $e');
    }
  }

  Future<void> _showFailureNotification() async {
    try {
      final FlutterLocalNotificationsPlugin notifications =
          FlutterLocalNotificationsPlugin();

      await notifications.show(
        widget.documentId.hashCode,
        '❌ Processing Failed',
        'There was an error processing "${widget.fileName}". Please try again.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'document_processing',
            'Document Processing',
            channelDescription: 'Notifications for document processing status',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      Logger.error('Error showing notification: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentPhase = _getCurrentPhase(_progress);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Processing Document'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Main Progress Card
            _buildMainProgressCard(context, colorScheme, currentPhase),

            const SizedBox(height: 24),

            // Phase Timeline
            _buildPhaseTimeline(context, colorScheme),

            const SizedBox(height: 24),

            // Details Card (chunks, topics)
            if (_status == 'processing' || _status == 'completed')
              _buildDetailsCard(context, colorScheme),

            // Error Card
            if (_status == 'failed' && _error != null)
              _buildErrorCard(context, colorScheme),

            // Completion Card
            if (_status == 'completed')
              _buildCompletionCard(context, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildMainProgressCard(
    BuildContext context,
    ColorScheme colorScheme,
    ProcessingPhase currentPhase,
  ) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Animated Icon
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _status == 'processing'
                      ? 1.0 + (_pulseController.value * 0.1)
                      : 1.0,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color:
                          _getStatusColor(colorScheme).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getStatusIcon(),
                      size: 48,
                      color: _getStatusColor(colorScheme),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // File name
            Text(
              widget.fileName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 8),

            // Status text
            Text(
              _getStatusText(),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
            ),

            const SizedBox(height: 24),

            // Progress percentage
            Text(
              '${_progress.toInt()}%',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _getStatusColor(colorScheme),
                  ),
            ),

            const SizedBox(height: 16),

            // Progress bar
            AnimatedProgressIndicator(
              value: _progress / 100,
              height: 12,
              color: _getStatusColor(colorScheme),
              backgroundColor: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              animationDuration: const Duration(milliseconds: 800),
            ),

            const SizedBox(height: 12),

            // Current phase description
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  currentPhase.icon,
                  size: 16,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  _currentPhase,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0);
  }

  Widget _buildPhaseTimeline(BuildContext context, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Processing Phases',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ..._phases.asMap().entries.map((entry) {
              final index = entry.key;
              final phase = entry.value;
              final isCompleted = _progress >= phase.progressRange[1];
              final isActive = _progress >= phase.progressRange[0] &&
                  _progress < phase.progressRange[1];

              return _buildPhaseItem(
                context,
                colorScheme,
                phase,
                isCompleted: isCompleted,
                isActive: isActive,
                isLast: index == _phases.length - 1,
              );
            }),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: 100.ms)
        .slideY(begin: 0.1, end: 0);
  }

  Widget _buildPhaseItem(
    BuildContext context,
    ColorScheme colorScheme,
    ProcessingPhase phase, {
    required bool isCompleted,
    required bool isActive,
    required bool isLast,
  }) {
    final color = isCompleted
        ? Colors.green
        : isActive
            ? colorScheme.primary
            : colorScheme.onSurface.withValues(alpha: 0.3);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isCompleted || isActive
                      ? color.withValues(alpha: 0.1)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: isCompleted
                    ? Icon(Icons.check, size: 16, color: color)
                    : isActive
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(color),
                            ),
                          )
                        : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color:
                        isCompleted ? Colors.green : colorScheme.outlineVariant,
                  ),
                ),
            ],
          ),

          const SizedBox(width: 12),

          // Phase details
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(phase.icon, size: 18, color: color),
                      const SizedBox(width: 8),
                      Text(
                        phase.name,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'IN PROGRESS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    phase.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(BuildContext context, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Processing Details',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // Chunks progress
            if (_totalChunks > 0) ...[
              Row(
                children: [
                  const Icon(Icons.grid_view, size: 18),
                  const SizedBox(width: 8),
                  Text('Chunks: $_processedChunks / $_totalChunks'),
                  const Spacer(),
                  Text(
                    '${((_processedChunks / _totalChunks) * 100).toInt()}%',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AnimatedProgressIndicator(
                value: _totalChunks > 0 ? _processedChunks / _totalChunks : 0,
                height: 6,
                borderRadius: BorderRadius.circular(4),
                animationDuration: const Duration(milliseconds: 800),
              ),
              const SizedBox(height: 16),
            ],

            // Extracted topics
            if (_extractedTopics.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(Icons.topic, size: 18, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text('${_extractedTopics.length} topics extracted'),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _extractedTopics.take(8).map((topic) {
                  return Chip(
                    label: Text(topic, style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  );
                }).toList(),
              ),
              if (_extractedTopics.length > 8)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '+${_extractedTopics.length - 8} more',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ),
            ],

            // Flashcards
            if (_flashcardCount > 0) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.style, size: 18, color: Colors.orange),
                  const SizedBox(width: 8),
                  Text('$_flashcardCount flashcards generated'),
                ],
              ),
            ],
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: 200.ms)
        .slideY(begin: 0.1, end: 0);
  }

  Widget _buildErrorCard(BuildContext context, ColorScheme colorScheme) {
    return Card(
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: colorScheme.error),
                const SizedBox(width: 8),
                Text(
                  'Processing Failed',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'An unknown error occurred',
              style: TextStyle(color: colorScheme.onErrorContainer),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                // Retry logic
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).shake();
  }

  Widget _buildCompletionCard(BuildContext context, ColorScheme colorScheme) {
    return Card(
      color: Colors.green.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 48),
            const SizedBox(height: 12),
            Text(
              'Processing Complete! 🎉',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your study materials are ready',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStatChip(
                    Icons.topic, '${_extractedTopics.length} Topics'),
                const SizedBox(width: 12),
                _buildStatChip(Icons.style, '$_flashcardCount Cards'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushReplacementNamed('/flashcards');
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Study Now'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: 200.ms)
        .scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildStatChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.green),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getStatusIcon() {
    switch (_status) {
      case 'pending':
        return Icons.hourglass_empty;
      case 'processing':
        return Icons.sync;
      case 'completed':
        return Icons.check_circle;
      case 'failed':
        return Icons.error;
      default:
        return Icons.help_outline;
    }
  }

  Color _getStatusColor(ColorScheme colorScheme) {
    switch (_status) {
      case 'pending':
        return colorScheme.secondary;
      case 'processing':
        return colorScheme.primary;
      case 'completed':
        return Colors.green;
      case 'failed':
        return colorScheme.error;
      default:
        return colorScheme.onSurface;
    }
  }

  String _getStatusText() {
    switch (_status) {
      case 'pending':
        return 'Waiting in queue...';
      case 'processing':
        return 'Processing your document...';
      case 'completed':
        return 'Processing complete!';
      case 'failed':
        return 'Processing failed';
      default:
        return 'Unknown status';
    }
  }
}

/// Model for processing phases
class ProcessingPhase {
  final String name;
  final String description;
  final IconData icon;
  final List<int> progressRange; // [start, end]

  const ProcessingPhase({
    required this.name,
    required this.description,
    required this.icon,
    required this.progressRange,
  });
}

/// Floating notification banner that can be shown on any screen
class ProcessingNotificationBanner extends StatelessWidget {
  final String documentId;
  final String fileName;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const ProcessingNotificationBanner({
    super.key,
    required this.documentId,
    required this.fileName,
    this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('documents')
          .doc(documentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final status = data['processingStatus'] as String? ?? 'pending';
        final progress = (data['processingProgress'] as num?)?.toDouble() ?? 0;

        // Hide if completed
        if (status == 'completed' || status == 'failed') {
          return const SizedBox.shrink();
        }

        return Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: progress / 100,
                          strokeWidth: 3,
                        ),
                        Text(
                          '${progress.toInt()}%',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Processing: $fileName',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _getPhaseText(progress),
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onDismiss != null)
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: onDismiss,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            ),
          ),
        ).animate().slideY(begin: -1, end: 0, duration: 300.ms).fadeIn();
      },
    );
  }

  String _getPhaseText(double progress) {
    if (progress < 10) return 'Uploading...';
    if (progress < 30) return 'Extracting text...';
    if (progress < 40) return 'Chunking document...';
    if (progress < 80) return 'AI analysis...';
    if (progress < 95) return 'Generating flashcards...';
    return 'Finalizing...';
  }
}
