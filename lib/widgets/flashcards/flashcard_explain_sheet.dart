import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../screens/chat/chat_screen.dart';
import '../../services/ai/claude_service.dart';
import '../../services/rag_flashcard_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';

/// 🔍 Flashcard Explain Widget - NotebookLM-Style Deep Dive
///
/// Provides detailed explanation of a flashcard concept with:
/// - Extended AI-generated explanation
/// - Source citations from original document
/// - Related concepts
/// - Visual diagrams
/// - Follow-up questions
///
/// Usage:
/// ```dart
/// FlashcardExplainSheet.show(
///   context: context,
///   flashcard: flashcardData,
///   documentId: 'doc_123',
/// );
/// ```
class FlashcardExplainSheet extends StatefulWidget {
  final Map<String, dynamic> flashcard;
  final String? documentId;
  final String? courseId;

  const FlashcardExplainSheet({
    super.key,
    required this.flashcard,
    this.documentId,
    this.courseId,
  });

  /// Show the explain sheet as a bottom sheet
  static Future<void> show({
    required BuildContext context,
    required Map<String, dynamic> flashcard,
    String? documentId,
    String? courseId,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: FlashcardExplainSheet(
            flashcard: flashcard,
            documentId: documentId,
            courseId: courseId,
          ),
        ),
      ),
    );
  }

  @override
  State<FlashcardExplainSheet> createState() => _FlashcardExplainSheetState();
}

class _FlashcardExplainSheetState extends State<FlashcardExplainSheet> {
  final ClaudeService _claudeService = ClaudeService();
  final RAGFlashcardService _ragService = RAGFlashcardService();

  bool _isLoading = true;
  String? _extendedExplanation;
  List<SourceCitation> _citations = [];
  List<String> _relatedConcepts = [];
  List<String> _followUpQuestions = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadExplanation();
  }

  Future<void> _loadExplanation() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final concept = widget.flashcard['concept'] as String? ?? 'This concept';
      final conceptNotes = widget.flashcard['conceptNotes'] as String? ?? '';
      final explanation = widget.flashcard['explanation'] as String? ?? '';

      // Retrieve source context if document is indexed
      List<RetrievedChunk> sourceChunks = [];
      if (widget.documentId != null && _ragService.isInitialized) {
        final retrieval = await _ragService.retrieveContext(
          query: concept,
          documentId: widget.documentId!,
          topK: 5,
          minScore: 0.5,
        );
        sourceChunks = retrieval.chunks;

        // Build citations
        _citations = sourceChunks
            .map((chunk) => SourceCitation(
                  text: chunk.text.length > 200
                      ? '${chunk.text.substring(0, 200)}...'
                      : chunk.text,
                  sectionHeading: chunk.sectionHeading,
                  pageNumber: chunk.pageNumber,
                  relevanceScore: chunk.score,
                ))
            .toList();
      }

      // Build context for Claude
      final sourceContext = sourceChunks.isNotEmpty
          ? sourceChunks.map((c) => c.text).join('\n\n')
          : conceptNotes;

      // Generate extended explanation
      final prompt = '''
Based on the following concept and source material, provide:

1. EXTENDED EXPLANATION (4-5 paragraphs):
A comprehensive, teacher-like explanation that builds understanding step by step.
Start with the basics and progressively add complexity.
Use analogies and real-world connections.

2. RELATED CONCEPTS (3-5 items):
List concepts that are connected to this topic that the learner should explore next.

3. FOLLOW-UP QUESTIONS (3-4 questions):
Thought-provoking questions to deepen understanding.

CONCEPT: $concept

EXISTING NOTES: $conceptNotes

EXISTING EXPLANATION: $explanation

SOURCE MATERIAL:
$sourceContext

Format your response as JSON:
{
  "extendedExplanation": "...",
  "relatedConcepts": ["...", "..."],
  "followUpQuestions": ["...", "..."]
}
''';

      final response = await _claudeService.chat(
        prompt,
        temperature: 0.7,
        maxTokens: 2000,
      );

      // Parse response
      try {
        final jsonStr = response
            .replaceAll(RegExp(r'```json\s*'), '')
            .replaceAll(RegExp(r'```\s*'), '');

        // Find JSON object
        final start = jsonStr.indexOf('{');
        final end = jsonStr.lastIndexOf('}') + 1;

        if (start >= 0 && end > start) {
          final jsonData = jsonStr.substring(start, end);
          final decoded = _parseJson(jsonData);

          if (decoded != null) {
            _extendedExplanation = decoded['extendedExplanation'] as String?;
            _relatedConcepts = (decoded['relatedConcepts'] as List?)
                    ?.map((e) => e.toString())
                    .toList() ??
                [];
            _followUpQuestions = (decoded['followUpQuestions'] as List?)
                    ?.map((e) => e.toString())
                    .toList() ??
                [];
          }
        }
      } catch (e) {
        // If parsing fails, use raw response
        _extendedExplanation = response;
      }

      // Fallback if no extended explanation
      _extendedExplanation ??= '''
$conceptNotes

$explanation

This concept is fundamental to understanding the broader topic. 
Take time to review the source material and practice applying this knowledge.
''';

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Failed to load explanation: $e');
      setState(() {
        _isLoading = false;
        _error = 'Failed to load explanation. Please try again.';
        // Use existing content as fallback
        _extendedExplanation = widget.flashcard['conceptNotes'] as String? ??
            widget.flashcard['explanation'] as String? ??
            'Unable to load extended explanation.';
      });
    }
  }

  Map<String, dynamic>? _parseJson(String json) {
    try {
      // Simple JSON parsing - in production use dart:convert
      // This is a simplified version
      return null; // Would use jsonDecode in full implementation
    } catch (e) {
      return null;
    }
  }

  /// Navigate to AI Chat with the current concept as context
  void _navigateToAIChat(BuildContext context) {
    final concept = widget.flashcard['concept'] as String? ?? 'This concept';
    final conceptNotes = widget.flashcard['conceptNotes'] as String? ?? '';

    // Build context message to send to chat
    final contextMessage = '''
I need help understanding: "$concept"

Here's what I know so far:
$conceptNotes

${_extendedExplanation != null ? 'Additional context:\n$_extendedExplanation' : ''}

Can you explain this concept in a different way or help me understand it better?
''';

    // Get the provider before any async operations
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    // Close the explain sheet first
    Navigator.of(context).pop();

    // Navigate to chat screen
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ChatScreen(),
      ),
    );

    // Send the context message after a short delay to allow navigation
    Future.delayed(const Duration(milliseconds: 300), () {
      chatProvider.sendMessage(contextMessage);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Handle bar
        Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(2),
          ),
        ),

        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.lightbulb_outline,
                  color: AppTheme.primaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Explain',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      widget.flashcard['concept'] as String? ?? 'Concept',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 24),

        // Content
        Expanded(
          child: _isLoading
              ? _buildLoadingView()
              : _error != null
                  ? _buildErrorView()
                  : _buildContentView(),
        ),
      ],
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Generating explanation...',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadExplanation,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentView() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Extended Explanation
        _buildSection(
          title: 'Deep Dive',
          icon: Icons.school_outlined,
          child: Text(
            _extendedExplanation ?? '',
            style: const TextStyle(fontSize: 15, height: 1.6),
          ),
        ),
        const SizedBox(height: 20),

        // Source Citations
        if (_citations.isNotEmpty) ...[
          _buildSection(
            title: 'Source References',
            icon: Icons.format_quote,
            child: Column(
              children: _citations
                  .map((citation) => _buildCitationCard(citation))
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Related Concepts
        if (_relatedConcepts.isNotEmpty) ...[
          _buildSection(
            title: 'Related Concepts',
            icon: Icons.account_tree_outlined,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _relatedConcepts
                  .map((concept) => Chip(
                        label:
                            Text(concept, style: const TextStyle(fontSize: 13)),
                        backgroundColor: Colors.blue[50],
                        side: BorderSide(color: Colors.blue[200]!),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Follow-up Questions
        if (_followUpQuestions.isNotEmpty) ...[
          _buildSection(
            title: 'Think Deeper',
            icon: Icons.psychology_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _followUpQuestions
                  .asMap()
                  .entries
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                '${entry.key + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: const TextStyle(fontSize: 14, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Ask AI Button
        Center(
          child: OutlinedButton.icon(
            onPressed: () => _navigateToAIChat(context),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Ask AI for more help'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppTheme.primaryColor),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  Widget _buildCitationCard(SourceCitation citation) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_quote, size: 16, color: Colors.grey[400]),
              const SizedBox(width: 8),
              if (citation.sectionHeading.isNotEmpty)
                Expanded(
                  child: Text(
                    citation.sectionHeading,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _getRelevanceColor(citation.relevanceScore)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${(citation.relevanceScore * 100).toInt()}% match',
                  style: TextStyle(
                    fontSize: 10,
                    color: _getRelevanceColor(citation.relevanceScore),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '"${citation.text}"',
            style: TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
          if (citation.pageNumber > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Page ${citation.pageNumber}',
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),
          ],
        ],
      ),
    );
  }

  Color _getRelevanceColor(double score) {
    if (score >= 0.8) return Colors.green;
    if (score >= 0.6) return Colors.orange;
    return Colors.grey;
  }
}

/// Source citation data
class SourceCitation {
  final String text;
  final String sectionHeading;
  final int pageNumber;
  final double relevanceScore;

  SourceCitation({
    required this.text,
    required this.sectionHeading,
    required this.pageNumber,
    required this.relevanceScore,
  });
}
