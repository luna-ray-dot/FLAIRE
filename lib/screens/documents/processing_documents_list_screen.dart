import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';
import 'document_processing_screen.dart';

/// Screen that shows all documents currently being processed
/// in the background with their progress status
class ProcessingDocumentsListScreen extends StatefulWidget {
  const ProcessingDocumentsListScreen({super.key});

  @override
  State<ProcessingDocumentsListScreen> createState() =>
      _ProcessingDocumentsListScreenState();
}

class _ProcessingDocumentsListScreenState
    extends State<ProcessingDocumentsListScreen> {
  Stream<QuerySnapshot>? _processingDocsStream;

  @override
  void initState() {
    super.initState();
    _initStream();
  }

  void _initStream() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      _processingDocsStream = FirebaseFirestore.instance
          .collection('users')
          .doc(authProvider.user!.id)
          .collection('processing_documents')
          .orderBy('createdAt', descending: true)
          .snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Processing Documents'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _initStream()),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _processingDocsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading documents',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    snapshot.error.toString(),
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          // Separate into processing and completed
          final processingDocs = docs.where((doc) {
            final status = doc.data() as Map<String, dynamic>?;
            return status?['status'] != 'completed' &&
                status?['status'] != 'error';
          }).toList();

          final completedDocs = docs.where((doc) {
            final status = doc.data() as Map<String, dynamic>?;
            return status?['status'] == 'completed' ||
                status?['status'] == 'error';
          }).toList();

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 80,
                    color: colorScheme.primary.withValues(alpha: 0.5),
                  ).animate().scale(delay: 200.ms, duration: 500.ms).fadeIn(),
                  const SizedBox(height: 24),
                  Text(
                    'No Documents Processing',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All your documents have been processed.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Upload New Document'),
                  ),
                ],
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              // Currently Processing Section
              if (processingDocs.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sync,
                          color: colorScheme.primary,
                        )
                            .animate(onPlay: (c) => c.repeat())
                            .rotate(duration: 2000.ms),
                        const SizedBox(width: 8),
                        Text(
                          'Currently Processing (${processingDocs.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final doc = processingDocs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      return _ProcessingDocumentCard(
                        documentId: doc.id,
                        data: data,
                        onTap: () => _navigateToDetail(doc.id, data),
                      ).animate(delay: (index * 100).ms).fadeIn().slideX();
                    },
                    childCount: processingDocs.length,
                  ),
                ),
              ],

              // Completed Section
              if (completedDocs.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Recently Completed (${completedDocs.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final doc = completedDocs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      return _CompletedDocumentCard(
                        documentId: doc.id,
                        data: data,
                        onClearHistory: () => _clearDocument(doc.id),
                      ).animate(delay: (index * 50).ms).fadeIn();
                    },
                    childCount: completedDocs.length,
                  ),
                ),
              ],

              // Bottom spacing
              const SliverToBoxAdapter(
                child: SizedBox(height: 100),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.upload_file),
        label: const Text('Upload'),
      ),
    );
  }

  void _navigateToDetail(String documentId, Map<String, dynamic> data) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DocumentProcessingScreen(
          documentId: documentId,
          fileName: data['fileName'] ?? 'Document',
        ),
      ),
    );
  }

  Future<void> _clearDocument(String documentId) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(authProvider.user!.id)
            .collection('processing_documents')
            .doc(documentId)
            .delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Document removed from history')),
          );
        }
      }
    } catch (e) {
      Logger.error('Error clearing document: $e');
    }
  }
}

/// Card showing a document currently being processed
class _ProcessingDocumentCard extends StatelessWidget {
  final String documentId;
  final Map<String, dynamic> data;
  final VoidCallback onTap;

  const _ProcessingDocumentCard({
    required this.documentId,
    required this.data,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final fileName = data['fileName'] ?? 'Unknown';
    final status = data['status'] ?? 'pending';
    final progress = (data['progress'] ?? 0).toDouble();
    final currentPhase = data['currentPhase'] ?? 'Processing...';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.description,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentPhase,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: status),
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
                        style: theme.textTheme.labelSmall,
                      ),
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 8,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.visibility, size: 18),
                    label: const Text('View Details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card showing a completed/errored document
class _CompletedDocumentCard extends StatelessWidget {
  final String documentId;
  final Map<String, dynamic> data;
  final VoidCallback onClearHistory;

  const _CompletedDocumentCard({
    required this.documentId,
    required this.data,
    required this.onClearHistory,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final fileName = data['fileName'] ?? 'Unknown';
    final status = data['status'] ?? 'completed';
    final isError = status == 'error';
    final flashcardCount = data['flashcardCount'] ?? 0;
    final completedAt = data['completedAt'] as Timestamp?;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isError
                ? colorScheme.errorContainer
                : Colors.green.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            isError ? Icons.error : Icons.check_circle,
            color: isError ? colorScheme.error : Colors.green,
          ),
        ),
        title: Text(
          fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          isError
              ? data['error'] ?? 'Processing failed'
              : '$flashcardCount flashcards generated',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (completedAt != null)
              Text(
                _formatTime(completedAt.toDate()),
                style: theme.textTheme.bodySmall,
              ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: onClearHistory,
              tooltip: 'Remove from history',
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

/// Status badge widget
class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, icon, label) = switch (status) {
      'pending' => (Colors.orange, Icons.hourglass_empty, 'Pending'),
      'uploading' => (Colors.blue, Icons.cloud_upload, 'Uploading'),
      'processing' => (Colors.purple, Icons.sync, 'Processing'),
      'generating' => (Colors.teal, Icons.auto_awesome, 'Generating'),
      'completed' => (Colors.green, Icons.check_circle, 'Done'),
      'error' => (Colors.red, Icons.error, 'Error'),
      _ => (Colors.grey, Icons.help, 'Unknown'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
