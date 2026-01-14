import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Widget that shows real-time document processing progress
/// Connects to Firebase Firestore to monitor Cloud Function progress
class DocumentProcessingProgress extends StatelessWidget {
  final String documentId;
  final VoidCallback? onComplete;
  final VoidCallback? onError;

  const DocumentProcessingProgress({
    super.key,
    required this.documentId,
    this.onComplete,
    this.onError,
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
          return _buildLoadingState(context);
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final status = data['processingStatus'] as String? ?? 'pending';
        final progress = (data['processingProgress'] as num?)?.toDouble() ?? 0;
        final totalChunks = data['totalChunks'] as int? ?? 0;
        final processedChunks = data['processedChunks'] as int? ?? 0;
        final error = data['processingError'] as String?;
        final topics = List<String>.from(data['extractedTopics'] ?? []);
        final flashcardCount = data['generatedCardCount'] as int? ?? 0;

        // Handle completion
        if (status == 'completed' && onComplete != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => onComplete!());
        }

        // Handle error
        if (status == 'failed' && onError != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => onError!());
        }

        return _buildProgressCard(
          context,
          status: status,
          progress: progress,
          totalChunks: totalChunks,
          processedChunks: processedChunks,
          error: error,
          topics: topics,
          flashcardCount: flashcardCount,
        );
      },
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Connecting to processing service...',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard(
    BuildContext context, {
    required String status,
    required double progress,
    required int totalChunks,
    required int processedChunks,
    String? error,
    required List<String> topics,
    required int flashcardCount,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with status icon
            Row(
              children: [
                _buildStatusIcon(status, colorScheme),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getStatusTitle(status),
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      Text(
                        _getStatusDescription(
                            status, processedChunks, totalChunks),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface.withValues(alpha: 0.7),
                            ),
                      ),
                    ],
                  ),
                ),
                if (status == 'processing' || status == 'pending')
                  Text(
                    '${progress.toInt()}%',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Progress bar
            if (status == 'processing' || status == 'pending')
              Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress / 100,
                      minHeight: 8,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (totalChunks > 0)
                    Text(
                      'Processing chunk $processedChunks of $totalChunks',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),

            // Error message
            if (status == 'failed' && error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: colorScheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error,
                        style: TextStyle(color: colorScheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Completed state - show results
            if (status == 'completed') ...[
              const SizedBox(height: 16),
              _buildCompletedResults(context, topics, flashcardCount),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildStatusIcon(String status, ColorScheme colorScheme) {
    switch (status) {
      case 'pending':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.hourglass_empty, color: colorScheme.onSurface),
        );
      case 'processing':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.sync, color: colorScheme.primary)
              .animate(onPlay: (c) => c.repeat())
              .rotate(duration: 1000.ms),
        );
      case 'completed':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_circle, color: Colors.green),
        ).animate().scale(duration: 300.ms);
      case 'failed':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.errorContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.error, color: colorScheme.error),
        );
      default:
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.help_outline, color: colorScheme.onSurface),
        );
    }
  }

  String _getStatusTitle(String status) {
    switch (status) {
      case 'pending':
        return 'Queued for Processing';
      case 'processing':
        return 'Processing Document';
      case 'completed':
        return 'Processing Complete! 🎉';
      case 'failed':
        return 'Processing Failed';
      default:
        return 'Unknown Status';
    }
  }

  String _getStatusDescription(String status, int processed, int total) {
    switch (status) {
      case 'pending':
        return 'Your document is in the queue. Processing will start shortly.';
      case 'processing':
        if (total > 0) {
          return 'Analyzing content and extracting key concepts...';
        }
        return 'Starting document analysis...';
      case 'completed':
        return 'All content has been extracted and processed.';
      case 'failed':
        return 'An error occurred during processing.';
      default:
        return '';
    }
  }

  Widget _buildCompletedResults(
    BuildContext context,
    List<String> topics,
    int flashcardCount,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              Text(
                'Processing Results',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Topics extracted
          if (topics.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.topic, size: 16, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  '${topics.length} Topics Extracted:',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: topics.take(5).map((topic) {
                return Chip(
                  label: Text(topic, style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
            if (topics.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+${topics.length - 5} more topics',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey,
                      ),
                ),
              ),
            const SizedBox(height: 12),
          ],

          // Flashcards generated
          if (flashcardCount > 0)
            Row(
              children: [
                const Icon(Icons.style, size: 16, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  '$flashcardCount Flashcards Generated',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0);
  }
}

/// Dialog to show when a large document is being processed in background
class BackgroundProcessingDialog extends StatelessWidget {
  final String documentId;
  final String fileName;
  final VoidCallback onDismiss;

  const BackgroundProcessingDialog({
    super.key,
    required this.documentId,
    required this.fileName,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.cloud_upload, color: Colors.blue),
          const SizedBox(width: 12),
          const Expanded(child: Text('Large Document Detected')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '"$fileName" is being processed in the background.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.blue, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You\'ll receive a notification when processing is complete. Feel free to continue using the app!',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                'Estimated time: 2-5 minutes',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            // Navigate to documents list to see progress
          },
          child: const Text('View Progress'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            onDismiss();
          },
          child: const Text('Got it!'),
        ),
      ],
    );
  }
}

/// Shows a list of documents currently being processed
class ProcessingDocumentsList extends StatelessWidget {
  final String userId;

  const ProcessingDocumentsList({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('documents')
          .where('userId', isEqualTo: userId)
          .where('processingStatus', whereIn: ['pending', 'processing'])
          .orderBy('uploadedAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data!.docs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_sync,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Processing Documents',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
            ...docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return ListTile(
                leading: _buildMiniProgress(
                  (data['processingProgress'] as num?)?.toDouble() ?? 0,
                ),
                title: Text(
                  data['fileName'] as String? ?? 'Document',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  _getStatusText(
                      data['processingStatus'] as String? ?? 'pending'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                trailing: Text(
                  '${((data['processingProgress'] as num?)?.toInt() ?? 0)}%',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildMiniProgress(double progress) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress / 100,
            strokeWidth: 3,
          ),
          Icon(
            Icons.description,
            size: 16,
            color: Colors.grey[600],
          ),
        ],
      ),
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'Queued...';
      case 'processing':
        return 'Processing...';
      default:
        return status;
    }
  }
}
