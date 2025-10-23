// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/audio_learning_service.dart';
import '../../models/audio_learning.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class AudioFlashcardsScreen extends StatefulWidget {
  const AudioFlashcardsScreen({super.key});

  @override
  State<AudioFlashcardsScreen> createState() => _AudioFlashcardsScreenState();
}

class _AudioFlashcardsScreenState extends State<AudioFlashcardsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedSubject = 'all';
  String _selectedDifficulty = 'all';
  bool _isPlaying = false;
  int _currentCardIndex = 0;
  bool _isLoading = true;
  String? _error;
  final Set<String> _revealed = <String>{};
  List<AudioFlashcard> _flashcards = [];

  @override
  void initState() {
    super.initState();
    _loadAudioFlashcards();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAudioFlashcards() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('audio_flashcards')
          .orderBy('createdAt', descending: true)
          .get();
      final items = snapshot.docs
          .map((doc) => AudioFlashcard.fromFirestore(doc))
          .toList();
      if (!mounted) return;
      setState(() {
        _flashcards = items;
        _currentCardIndex = 0;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load audio flashcards: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Audio Flashcards',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateFlashcardDialog,
          ),
        ],
      ),
      body: Column(
        children: [
            // Frosted info banner (uses dart:ui ImageFilter.blur)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    'Track your progress and explore features.',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

          _buildSearchAndFilters(),
          Expanded(
            child: _isLoading
                ? const LoadingWidget()
                : (_error != null)
                    ? ErrorDisplay(
                        message: _error,
                        onRetry: _loadAudioFlashcards,
                      )
                    : () {
                        final flashcards = _filterAudioFlashcards(_flashcards);
                        if (flashcards.isEmpty) return _buildEmptyState();
                        return _buildFlashcardDeck(flashcards);
                      }(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search audio flashcards...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (value) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSubject,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Subjects')),
                    DropdownMenuItem(
                        value: 'vocabulary', child: Text('Vocabulary')),
                    DropdownMenuItem(
                        value: 'pronunciation', child: Text('Pronunciation')),
                    DropdownMenuItem(value: 'phrases', child: Text('Phrases')),
                    DropdownMenuItem(value: 'grammar', child: Text('Grammar')),
                    DropdownMenuItem(
                        value: 'conversation', child: Text('Conversation')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedSubject = value ?? 'all';
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedDifficulty,
                  decoration: const InputDecoration(
                    labelText: 'Difficulty',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Levels')),
                    DropdownMenuItem(
                        value: 'beginner', child: Text('Beginner')),
                    DropdownMenuItem(
                        value: 'intermediate', child: Text('Intermediate')),
                    DropdownMenuItem(
                        value: 'advanced', child: Text('Advanced')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedDifficulty = value ?? 'all';
                    });
                  },
                ),
              ),
            ],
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
            Icons.headphones_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Audio Flashcards',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first audio flashcard to start learning with sound',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateFlashcardDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Flashcard'),
          ),
        ],
      ),
    );
  }

  Widget _buildFlashcardDeck(List<AudioFlashcard> flashcards) {
    if (flashcards.isEmpty) return const SizedBox.shrink();

    final currentCard = flashcards[_currentCardIndex];
    final progress = (_currentCardIndex + 1) / flashcards.length;

    return Column(
      children: [
        // Progress indicator
        Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Card ${_currentCardIndex + 1} of ${flashcards.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
        ),

        // Flashcard
        Expanded(
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(16),
              width: double.infinity,
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Audio controls
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              Theme.of(context).primaryColor.withValues(alpha: 0.1),
                        ),
                        child: IconButton(
                          onPressed: () => _playAudio(currentCard),
                          icon: Icon(
                            _isPlaying ? Icons.pause : Icons.play_arrow,
                            size: 60,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Question/Answer text
                      Text(
                        currentCard.question,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),

                      // Answer (initially hidden)
                      if (_revealed.contains(currentCard.id)) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            currentCard.answer,
                            style: Theme.of(context).textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Action buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          if (!_revealed.contains(currentCard.id))
                            ElevatedButton.icon(
                              onPressed: () => _showAnswer(currentCard),
                              icon: const Icon(Icons.visibility),
                              label: const Text('Show Answer'),
                            )
                          else ...[
                            ElevatedButton.icon(
                              onPressed: () => _markAsKnown(currentCard),
                              icon: const Icon(Icons.check),
                              label: const Text('Known'),
                              style: ElevatedButton.styleFrom(
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _markAsUnknown(currentCard),
                              icon: const Icon(Icons.close),
                              label: const Text('Unknown'),
                              style: ElevatedButton.styleFrom(
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // Navigation controls
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ElevatedButton.icon(
                onPressed: _currentCardIndex > 0 ? _previousCard : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
              ),
              ElevatedButton.icon(
                onPressed: _currentCardIndex < flashcards.length - 1
                    ? _nextCard
                    : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showCreateFlashcardDialog() {
    final questionController = TextEditingController();
    final answerController = TextEditingController();
    String subject = 'vocabulary';
    String difficulty = 'beginner';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Audio Flashcard'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: questionController,
                decoration: const InputDecoration(
                  labelText: 'Question',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: answerController,
                decoration: const InputDecoration(
                  labelText: 'Answer',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: subject,
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'vocabulary', child: Text('Vocabulary')),
                        DropdownMenuItem(
                            value: 'pronunciation',
                            child: Text('Pronunciation')),
                        DropdownMenuItem(
                            value: 'phrases', child: Text('Phrases')),
                        DropdownMenuItem(
                            value: 'grammar', child: Text('Grammar')),
                        DropdownMenuItem(
                            value: 'conversation', child: Text('Conversation')),
                      ],
                      onChanged: (value) {
                        subject = value ?? 'vocabulary';
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: difficulty,
                      decoration: const InputDecoration(
                        labelText: 'Difficulty',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'beginner', child: Text('Beginner')),
                        DropdownMenuItem(
                            value: 'intermediate', child: Text('Intermediate')),
                        DropdownMenuItem(
                            value: 'advanced', child: Text('Advanced')),
                      ],
                      onChanged: (value) {
                        difficulty = value ?? 'beginner';
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _createFlashcard(
              questionController.text.trim(),
              answerController.text.trim(),
              subject,
              difficulty,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _createFlashcard(
      String question, String answer, String subject, String difficulty) async {
    if (question.isEmpty || answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both question and answer')),
      );
      return;
    }

    final service = context.read<AudioLearningService>();

    try {
      await service.createAudioFlashcard(
        question: question,
        answer: answer,
        subject: subject,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Audio flashcard created successfully!')),
        );
        await _loadAudioFlashcards();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create flashcard: $e')),
        );
      }
    }
  }

  Future<void> _playAudio(AudioFlashcard flashcard) async {
    final service = context.read<AudioLearningService>();

    setState(() {
      _isPlaying = true;
    });

    try {
      await service.playAudioFlashcard(
          flashcard: flashcard, playQuestion: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to play audio: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }
    }
  }

  void _showAnswer(AudioFlashcard flashcard) {
    setState(() {
      _revealed.add(flashcard.id);
    });
  }

  Future<void> _markAsKnown(AudioFlashcard flashcard) async {
    _nextCard();
  }

  Future<void> _markAsUnknown(AudioFlashcard flashcard) async {
    _nextCard();
  }

  void _nextCard() {
    setState(() {
      if (_currentCardIndex < _getFilteredFlashcards().length - 1) {
        _currentCardIndex++;
      }
    });
  }

  void _previousCard() {
    setState(() {
      if (_currentCardIndex > 0) {
        _currentCardIndex--;
      }
    });
  }

  List<AudioFlashcard> _filterAudioFlashcards(List<AudioFlashcard> flashcards) {
    var filteredFlashcards = flashcards;

    // Filter by search query
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filteredFlashcards = filteredFlashcards
          .where((flashcard) =>
              flashcard.question.toLowerCase().contains(query) ||
              flashcard.answer.toLowerCase().contains(query))
          .toList();
    }

    // Filter by subject
    if (_selectedSubject != 'all') {
      filteredFlashcards = filteredFlashcards
          .where((flashcard) =>
              flashcard.subject.toLowerCase() == _selectedSubject)
          .toList();
    }

    // Filter by difficulty
    // Difficulty filter is not supported by the current model; no-op

    return filteredFlashcards;
  }

  List<AudioFlashcard> _getFilteredFlashcards() {
    return _filterAudioFlashcards(_flashcards);
  }
}
