import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/flashcard.dart';
import '../../core/events/app_event_bus.dart';
import 'flashcard_explain_sheet.dart';

/// Concept-Test Flashcard Widget for LEARN-THEN-TEST model
///
/// Front: Displays concept with detailed notes for reading and learning
/// Back: Shows example + question with multiple choice options + system grading
///
/// Key Features:
/// - Concept learning on front (not questions)
/// - Multiple choice testing on back
/// - Automatic grading (no self-rating)
/// - Wrong answers → Auto-add to review queue
/// - Performance tracking (attempts, correct attempts, last result)
class ConceptTestFlashcard extends StatefulWidget {
  const ConceptTestFlashcard({
    super.key,
    required this.flashcard,
    required this.onNext,
    this.onCorrect,
    this.onIncorrect,
  });

  final Flashcard flashcard;
  final VoidCallback onNext;
  final VoidCallback? onCorrect;
  final VoidCallback? onIncorrect;

  @override
  State<ConceptTestFlashcard> createState() => _ConceptTestFlashcardState();
}

class _ConceptTestFlashcardState extends State<ConceptTestFlashcard>
    with SingleTickerProviderStateMixin {
  bool _isFlipped = false;
  int? _selectedAnswer;
  bool _answered = false;
  bool _isCorrect = false;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _isFlipped = !_isFlipped;
    });
  }

  void _selectAnswer(int index) {
    if (_answered) return;
    setState(() {
      _selectedAnswer = index;
    });
  }

  Future<void> _submitAnswer() async {
    if (_selectedAnswer == null) return;

    final isCorrect = _selectedAnswer == widget.flashcard.correctAnswer;

    setState(() {
      _answered = true;
      _isCorrect = isCorrect;
    });

    // Record answer in Firestore
    await _recordAnswer(isCorrect);

    // 📢 Emit FlashcardReviewedEvent for cross-feature coordination
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    FlashcardReviewedEvent(
      userId: userId,
      flashcardId: widget.flashcard.id,
      subject: widget.flashcard.subjectId,
      topic: widget.flashcard.topic.isNotEmpty
          ? widget.flashcard.topic
          : (widget.flashcard.concept ?? 'Unknown'),
      // Map correct/incorrect to rating string
      rating: isCorrect ? 'correct' : 'incorrect',
      wasCorrect: isCorrect,
      responseTime: null, // Not tracked for concept-test cards
      metadata: {
        'type': 'concept_test',
        'concept': widget.flashcard.concept,
        'selectedAnswer': _selectedAnswer,
        'correctAnswer': widget.flashcard.correctAnswer,
      },
    ).emit();

    // Callback to parent
    if (isCorrect) {
      widget.onCorrect?.call();
    } else {
      widget.onIncorrect?.call();
      // Add to review queue
      await _addToReviewQueue();
    }
  }

  Future<void> _recordAnswer(bool correct) async {
    try {
      await FirebaseFirestore.instance
          .collection('flashcards')
          .doc(widget.flashcard.id)
          .update({
        'attempts': FieldValue.increment(1),
        'correctAttempts': correct ? FieldValue.increment(1) : 0,
        'lastResult': correct,
        'lastAttemptedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error recording answer: $e');
    }
  }

  Future<void> _addToReviewQueue() async {
    try {
      await FirebaseFirestore.instance.collection('review_queue').add({
        'userId': widget.flashcard.userId,
        'flashcardId': widget.flashcard.id,
        'scheduledFor': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 1)),
        ),
        'createdAt': FieldValue.serverTimestamp(),
        'priority': 'high',
      });
    } catch (e) {
      debugPrint('Error adding to review queue: $e');
    }
  }

  /// Show the deep-dive Explain sheet (NotebookLM-style)
  void _showExplainSheet() {
    // Convert Flashcard model to Map for the explain sheet
    final flashcardMap = {
      'id': widget.flashcard.id,
      'concept': widget.flashcard.concept,
      'conceptNotes': widget.flashcard.conceptNotes,
      'example': widget.flashcard.example,
      'question': widget.flashcard.question,
      'options': widget.flashcard.options,
      'correctAnswer': widget.flashcard.correctAnswer,
      'explanation': widget.flashcard.explanation,
      'topic': widget.flashcard.topic,
      'courseId': widget.flashcard.courseId,
    };

    FlashcardExplainSheet.show(
      context: context,
      flashcard: flashcardMap,
      courseId: widget.flashcard.courseId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flipAnimation,
      builder: (context, child) {
        final angle = _flipAnimation.value * 3.14159; // π radians = 180°
        final isFrontVisible = angle < 1.5708; // π/2 radians = 90°

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // Perspective
            ..rotateY(angle),
          child: isFrontVisible ? _buildFront() : _buildBack(),
        );
      },
    );
  }

  Widget _buildFront() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade50,
            Colors.blue.shade100,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header - Learning Phase
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.blue.shade700,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.school, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'LEARNING PHASE',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Concept Title
            Row(
              children: [
                Icon(Icons.lightbulb_outline,
                    color: Colors.orange.shade700, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.flashcard.concept ?? 'Concept',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade900,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
            Divider(color: Colors.blue.shade300, thickness: 2),
            const SizedBox(height: 24),

            // Concept Notes - For Reading and Learning
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  widget.flashcard.conceptNotes ?? '',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.6,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Instructions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Read and understand the concept above, then flip the card to test your knowledge.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Flip Button
            Center(
              child: ElevatedButton.icon(
                onPressed: _flipCard,
                icon: const Icon(Icons.flip, size: 24),
                label: const Text(
                  'Ready to Test? Flip Card',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 48, vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBack() {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()..rotateY(3.14159), // Flip 180° for text
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.green.shade50,
              Colors.green.shade100,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header - Testing Phase
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade700,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.quiz, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'TESTING PHASE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Example Section
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.orange.shade200, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.lightbulb,
                              color: Colors.orange.shade700, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'Example',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.flashcard.example ?? '',
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Question Section
                Row(
                  children: [
                    Icon(Icons.help_outline,
                        color: Colors.green.shade700, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Question',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Text(
                  widget.flashcard.question ?? '',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade900,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 20),

                // Multiple Choice Options
                ...widget.flashcard.options?.asMap().entries.map((entry) {
                      int index = entry.key;
                      String option = entry.value;

                      Color? borderColor;
                      Color? backgroundColor;
                      Widget? trailing;

                      if (_answered) {
                        if (index == widget.flashcard.correctAnswer) {
                          borderColor = Colors.green.shade600;
                          backgroundColor = Colors.green.shade100;
                          trailing = Icon(Icons.check_circle,
                              color: Colors.green.shade700, size: 28);
                        } else if (index == _selectedAnswer) {
                          borderColor = Colors.red.shade600;
                          backgroundColor = Colors.red.shade100;
                          trailing = Icon(Icons.cancel,
                              color: Colors.red.shade700, size: 28);
                        }
                      } else if (index == _selectedAnswer) {
                        borderColor = Colors.blue.shade600;
                        backgroundColor = Colors.blue.shade50;
                      }

                      return GestureDetector(
                        onTap: _answered ? null : () => _selectAnswer(index),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: backgroundColor ?? Colors.white,
                            border: Border.all(
                              color: borderColor ?? Colors.grey.shade300,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Radio<int>(
                                value: index,
                                groupValue: _selectedAnswer,
                                onChanged: _answered
                                    ? null
                                    : (val) => _selectAnswer(val!),
                                activeColor: _answered
                                    ? (index == widget.flashcard.correctAnswer
                                        ? Colors.green
                                        : Colors.red)
                                    : Colors.blue,
                              ),
                              Expanded(
                                child: Text(
                                  option,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.grey.shade800,
                                    fontWeight: _answered &&
                                            index ==
                                                widget.flashcard.correctAnswer
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (trailing != null) trailing,
                            ],
                          ),
                        ),
                      );
                    }).toList() ??
                    [],

                const SizedBox(height: 20),

                // Submit Button
                if (!_answered && _selectedAnswer != null)
                  Center(
                    child: ElevatedButton(
                      onPressed: _submitAnswer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 48, vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 4,
                      ),
                      child: const Text(
                        'Submit Answer',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                // Result and Explanation
                if (_answered) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _isCorrect
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _isCorrect
                            ? Colors.green.shade300
                            : Colors.red.shade300,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _isCorrect ? Icons.check_circle : Icons.cancel,
                              color: _isCorrect
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _isCorrect ? 'Correct!' : 'Incorrect',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: _isCorrect
                                    ? Colors.green.shade900
                                    : Colors.red.shade900,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 16),

                        // Explanation
                        Text(
                          'Explanation:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.flashcard.explanation ?? '',
                          style: TextStyle(
                            height: 1.5,
                            fontSize: 15,
                            color: Colors.grey.shade700,
                          ),
                        ),

                        // Wrong answer warning
                        if (!_isCorrect) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.shade300),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.schedule,
                                    color: Colors.orange.shade700, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Added to review queue - you\'ll see this again tomorrow',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.orange.shade900,
                                      fontWeight: FontWeight.w500,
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

                  const SizedBox(height: 24),

                  // Action Buttons Row (Explain + Next)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Explain Deep Dive Button
                      OutlinedButton.icon(
                        onPressed: () => _showExplainSheet(),
                        icon: const Icon(Icons.lightbulb_outline, size: 20),
                        label: const Text(
                          'Explain',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.amber.shade700,
                          side: BorderSide(color: Colors.amber.shade700),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Next Button
                      ElevatedButton.icon(
                        onPressed: widget.onNext,
                        icon: const Icon(Icons.arrow_forward, size: 24),
                        label: const Text(
                          'Next Flashcard',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 4,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 16),

                // Back to concept button
                if (!_answered)
                  Center(
                    child: TextButton.icon(
                      onPressed: _flipCard,
                      icon: const Icon(Icons.flip_to_back),
                      label: const Text('Back to Concept'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
