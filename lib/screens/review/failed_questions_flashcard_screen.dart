import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/review/review_flashcard.dart';

/// Beautiful flashcard screen for failed exam questions
/// Shows each failed question as an interactive flashcard with:
/// - Question on front
/// - Answer explanation and feedback on back
/// - Swipe or tap to flip
/// - Progress through all failed questions
class FailedQuestionsFlashcardScreen extends StatefulWidget {
  const FailedQuestionsFlashcardScreen({
    super.key,
    required this.subject,
    required this.topic,
  });

  final String subject;
  final String topic;

  @override
  State<FailedQuestionsFlashcardScreen> createState() =>
      _FailedQuestionsFlashcardScreenState();
}

class _FailedQuestionsFlashcardScreenState
    extends State<FailedQuestionsFlashcardScreen> {
  final PageController _pageController = PageController();
  List<Map<String, dynamic>> _failedQuestions = [];
  bool _isLoading = true;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadFailedQuestions();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadFailedQuestions() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('exam_submissions')
          .where('userId', isEqualTo: userId)
          .where('isGraded', isEqualTo: true)
          .orderBy('submittedAt', descending: true)
          .get();

      final questions = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final failedSections = data['failedSections'] as List<dynamic>? ?? [];

        for (final section in failedSections) {
          final sectionMap = section as Map<String, dynamic>;
          final sectionSubject = sectionMap['subject'] ?? '';
          final sectionTopic = sectionMap['topic'] ?? '';

          // Filter by subject and topic
          if (sectionSubject == widget.subject &&
              sectionTopic == widget.topic) {
            questions.add({
              'question': sectionMap['question'] ?? '',
              'userAnswer': sectionMap['userAnswer'] ?? '',
              'correctAnswer': sectionMap['correctAnswer'] ?? '',
              'feedback': sectionMap['feedback'] ?? '',
              'subject': sectionSubject,
              'topic': sectionTopic,
              'submittedAt': data['submittedAt'],
              'examId': doc.id,
            });
          }
        }
      }

      setState(() {
        _failedQuestions = questions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading questions: $e')),
        );
      }
    }
  }

  void _nextCard() {
    if (_currentIndex < _failedQuestions.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousCard() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              if (_isLoading)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_failedQuestions.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 80,
                          color: Colors.green,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Failed Questions',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Great job! You haven\'t failed any questions\nfor ${widget.topic}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: Column(
                    children: [
                      _buildProgressIndicator(),
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: _failedQuestions.length,
                          onPageChanged: (index) {
                            setState(() => _currentIndex = index);
                          },
                          itemBuilder: (context, index) {
                            return _buildFlashcard(_failedQuestions[index]);
                          },
                        ),
                      ),
                      _buildNavigationControls(),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.topic,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.subject,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          if (!_isLoading && _failedQuestions.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_failedQuestions.length} Failed',
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    if (_failedQuestions.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (_currentIndex + 1) / _failedQuestions.length,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${_currentIndex + 1}/${_failedQuestions.length}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlashcard(Map<String, dynamic> questionData) {
    final question = questionData['question'] as String;
    final userAnswer = questionData['userAnswer'] as String;
    final correctAnswer = questionData['correctAnswer'] as String;
    final feedback = questionData['feedback'] as String;
    final submittedAt = questionData['submittedAt'] as Timestamp?;
    // DIAGRAM FIELDS - Imagen 3 generated diagrams
    final diagramData = questionData['diagramData'] as String?;
    final diagramPrompt = questionData['diagramPrompt'] as String?;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: ReviewFlashcard(
        title: 'Failed Question',
        subtitle: submittedAt != null
            ? 'Failed on ${_formatDate(submittedAt.toDate())}'
            : 'Review this question',
        color: Colors.red,
        icon: Icons.error_outline,
        subject: widget.subject,
        tags: [widget.topic, 'failed', 'review'],
        frontContent: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'QUESTION',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            // DIAGRAM DISPLAY - Show diagram if available
            if (diagramData != null && diagramData.isNotEmpty) ...[
              _buildDiagramDisplay(diagramData, diagramPrompt),
              const SizedBox(height: 16),
            ],
            Text(
              question,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.red.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.close, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Answer:',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          userAnswer,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.flip_to_back, color: Colors.white60, size: 16),
                SizedBox(width: 8),
                Text(
                  'Tap to see correct answer',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
        ),
        backContent: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.green.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Correct Answer:',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          correctAnswer,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'EXPLANATION',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              feedback,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.6,
              ),
            ),
          ],
        ),
        actionButtons: [
          FlashcardActionButton(
            label: 'Practice Similar',
            icon: Icons.psychology,
            color: Colors.blue,
            onPressed: () => _practiceSimilar(questionData),
          ),
          FlashcardActionButton(
            label: 'Mark Reviewed',
            icon: Icons.check_circle,
            color: Colors.green,
            onPressed: () => _markReviewed(questionData),
          ),
        ],
      ),
    );
  }

  // DIAGRAM DISPLAY - Imagen 3 generated educational diagrams
  Widget _buildDiagramDisplay(String diagramData, String? diagramPrompt) {
    try {
      final imageBytes = base64Decode(diagramData);
      return Container(
        constraints: const BoxConstraints(
          maxHeight: 150,
          maxWidth: double.infinity,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            imageBytes,
            fit: BoxFit.contain,
            semanticLabel: diagramPrompt ?? 'Educational diagram for review',
            errorBuilder: (context, error, stackTrace) {
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error decoding diagram: $e');
      return const SizedBox.shrink();
    }
  }

  Widget _buildNavigationControls() {
    if (_failedQuestions.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ElevatedButton.icon(
            onPressed: _currentIndex > 0 ? _previousCard : null,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Previous'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white24,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
          ElevatedButton.icon(
            onPressed:
                _currentIndex < _failedQuestions.length - 1 ? _nextCard : null,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Next'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }

  Future<void> _practiceSimilar(Map<String, dynamic> questionData) async {
    // Navigate to AI practice screen for this topic
    Navigator.pushNamed(
      context,
      '/ai/weak-spot-practice',
      arguments: {
        'subject': questionData['subject'],
        'topic': questionData['topic'],
      },
    );
  }

  Future<void> _markReviewed(Map<String, dynamic> questionData) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error: User not authenticated'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final examId = questionData['examId'] as String?;
      if (examId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error: Exam ID not found'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Create review record in dedicated collection for analytics
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('question_reviews')
          .add({
        'examId': examId,
        'subject': questionData['subject'],
        'topic': questionData['topic'],
        'question': questionData['question'],
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewMethod': 'flashcard',
        'userAnswer': questionData['userAnswer'],
        'correctAnswer': questionData['correctAnswer'],
      });

      // Update exam submission with review timestamp
      await FirebaseFirestore.instance
          .collection('exam_submissions')
          .doc(examId)
          .update({
        'lastReviewedAt': FieldValue.serverTimestamp(),
        'reviewCount': FieldValue.increment(1),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Marked as reviewed! Progress tracked.'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        _nextCard();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error marking as reviewed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
