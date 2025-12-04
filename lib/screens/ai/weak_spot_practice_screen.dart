import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../../services/ai/claude_service.dart';
import '../../services/analytics/ai_analytics_service.dart';
import '../../services/weak_spot_enhancement_service.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';

/// Weak Spot Practice Screen
///
/// Specialized practice session for improving specific weak spots.
/// Features:
/// - AI-generated questions targeted at weak spot topic
/// - Real-time mastery tracking
/// - Progress visualization
/// - Integration with AIAnalyticsService for mastery updates
/// - Before/After mastery comparison
/// - Celebration of improvement
class WeakSpotPracticeScreen extends StatefulWidget {
  const WeakSpotPracticeScreen({
    super.key,
    required this.subject,
    required this.topic,
    this.initialMastery = 0.0,
  });

  final String subject;
  final String topic;
  final double initialMastery;

  @override
  State<WeakSpotPracticeScreen> createState() => _WeakSpotPracticeScreenState();
}

class _WeakSpotPracticeScreenState extends State<WeakSpotPracticeScreen> {
  final _claudeService = ClaudeService();
  final _aiAnalyticsService = AIAnalyticsService();
  final _enhancementService = WeakSpotEnhancementService();

  bool _isLoading = true;
  bool _isGeneratingQuestions = true;
  bool _isSessionComplete = false;

  List<Map<String, dynamic>> _questions = [];
  int _currentQuestionIndex = 0;
  int _correctAnswers = 0;
  int _totalTime = 0;
  Timer? _timer;
  String? _selectedAnswer;
  bool _showExplanation = false;

  final List<QuestionResult> _results = [];
  double _startingMastery = 0.0;
  double _endingMastery = 0.0;

  @override
  void initState() {
    super.initState();
    _startingMastery = widget.initialMastery;
    _generateQuestions();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _generateQuestions() async {
    setState(() {
      _isGeneratingQuestions = true;
      _isLoading = true;
    });

    try {
      // Generate contextual text for question generation
      final contextText = '''
Topic: ${widget.topic}
Subject: ${widget.subject}

This is a practice session to improve understanding of ${widget.topic} in ${widget.subject}.
Focus on common misconceptions, key concepts, and practical applications.
''';

      final questions = await _claudeService.generateQuestions(
        text: contextText,
        count: 10,
        difficulty: _getDifficultyFromMastery(_startingMastery),
        subject: widget.subject,
      );

      if (questions.isEmpty) {
        throw Exception('No questions generated');
      }

      setState(() {
        _questions = questions;
        _isGeneratingQuestions = false;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isGeneratingQuestions = false;
        });
        _showError('Failed to generate questions: $e');
        Navigator.of(context).pop();
      }
    }
  }

  String _getDifficultyFromMastery(double mastery) {
    if (mastery < 0.4) return 'easy';
    if (mastery < 0.7) return 'medium';
    return 'hard';
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isSessionComplete && mounted) {
        setState(() {
          _totalTime++;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_isSessionComplete) {
      return _buildCompletionScreen();
    }

    return _buildQuestionScreen();
  }

  Widget _buildLoadingScreen() {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text(
          'Loading Practice...',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(height: 24),
            Text(
              _isGeneratingQuestions
                  ? 'Generating personalized questions...'
                  : 'Loading practice session...',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Topic: ${widget.topic}',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionScreen() {
    final question = _questions[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / _questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.topic,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: AppTheme.successColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer, color: Colors.white, size: 16),
                const SizedBox(width: 4),
                Text(
                  _formatTime(_totalTime),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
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
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              _buildProgressHeader(progress),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildQuestionCard(question),
                      const SizedBox(height: 16),
                      _buildOptionsSection(question),
                      if (_showExplanation) ...[
                        const SizedBox(height: 16),
                        _buildExplanationCard(question),
                      ],
                      const SizedBox(height: 100), // Bottom padding for button
                    ],
                  ),
                ),
              ),
              _buildActionButton(question),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeader(double progress) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '$_correctAnswers correct',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question) {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color:
                        _getDifficultyColor(question['difficulty'] ?? 'medium'),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    (question['difficulty'] ?? 'medium').toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                if (question['hint'] != null)
                  IconButton(
                    icon: const Icon(Icons.lightbulb_outline,
                        color: Colors.amber),
                    onPressed: () => _showHint(question['hint']),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              question['question'] ?? '',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsSection(Map<String, dynamic> question) {
    final options = List<String>.from(question['options'] ?? []);

    return Column(
      children: options.map((option) {
        final isSelected = _selectedAnswer == option;
        final isCorrect = option == question['correctAnswer'];
        final showResult = _showExplanation;

        Color backgroundColor;
        Color borderColor;
        IconData? icon;

        if (showResult) {
          if (isCorrect) {
            backgroundColor = AppTheme.successColor.withValues(alpha: 0.2);
            borderColor = AppTheme.successColor;
            icon = Icons.check_circle;
          } else if (isSelected) {
            backgroundColor = AppTheme.errorColor.withValues(alpha: 0.2);
            borderColor = AppTheme.errorColor;
            icon = Icons.cancel;
          } else {
            backgroundColor = Colors.white.withValues(alpha: 0.1);
            borderColor = Colors.white.withValues(alpha: 0.3);
          }
        } else {
          if (isSelected) {
            backgroundColor = Colors.white.withValues(alpha: 0.2);
            borderColor = Colors.white;
          } else {
            backgroundColor = Colors.white.withValues(alpha: 0.1);
            borderColor = Colors.white.withValues(alpha: 0.3);
          }
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            onTap: _showExplanation ? null : () => _selectAnswer(option),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: 2),
              ),
              child: Row(
                children: [
                  if (showResult && icon != null) ...[
                    Icon(
                      icon,
                      color: isCorrect
                          ? AppTheme.successColor
                          : AppTheme.errorColor,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                  ] else if (isSelected) ...[
                    const Icon(
                      Icons.radio_button_checked,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                  ] else ...[
                    const Icon(
                      Icons.radio_button_unchecked,
                      color: Colors.white54,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      option,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildExplanationCard(Map<String, dynamic> question) {
    final isCorrect = _selectedAnswer == question['correctAnswer'];

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCorrect ? Icons.check_circle : Icons.info_outline,
                  color:
                      isCorrect ? AppTheme.successColor : AppTheme.primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  isCorrect ? 'Correct!' : 'Explanation',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              question['explanation'] ?? 'No explanation available.',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(Map<String, dynamic> question) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _selectedAnswer == null
                ? null
                : () {
                    if (_showExplanation) {
                      _nextQuestion();
                    } else {
                      _submitAnswer(question);
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: _showExplanation
                  ? AppTheme.primaryColor
                  : AppTheme.successColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              _showExplanation
                  ? (_currentQuestionIndex < _questions.length - 1
                      ? 'Next Question'
                      : 'Finish Practice')
                  : 'Submit Answer',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompletionScreen() {
    final accuracy = _questions.isEmpty
        ? 0
        : ((_correctAnswers / _questions.length) * 100).round();
    final masteryImprovement = _endingMastery - _startingMastery;
    final masteryImprovementPercent = (masteryImprovement * 100).round();

    return GradientScaffold(
      appBar: AppBar(
        title: const Text(
          'Practice Complete',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildCompletionHeader(accuracy),
            const SizedBox(height: 24),
            _buildMasteryComparison(masteryImprovementPercent),
            const SizedBox(height: 24),
            _buildSessionStats(),
            const SizedBox(height: 24),
            _buildResultsSummary(),
            const SizedBox(height: 24),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionHeader(int accuracy) {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              _getCompletionIcon(accuracy),
              size: 80,
              color: _getCompletionColor(accuracy),
            ),
            const SizedBox(height: 16),
            Text(
              _getCompletionTitle(accuracy),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You scored $accuracy% accuracy!',
              style: TextStyle(
                color: _getCompletionColor(accuracy),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Topic: ${widget.topic}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasteryComparison(int improvementPercent) {
    final startPercent = (_startingMastery * 100).round();
    final endPercent = (_endingMastery * 100).round();
    final improved = improvementPercent > 0;

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  improved ? Icons.trending_up : Icons.trending_flat,
                  color: improved ? AppTheme.successColor : Colors.orange,
                  size: 24,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Mastery Progress',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMasteryColumn('Before', startPercent, Colors.orange),
                Icon(
                  improved ? Icons.arrow_forward : Icons.trending_flat,
                  color: Colors.white,
                  size: 32,
                ),
                _buildMasteryColumn('After', endPercent, AppTheme.successColor),
              ],
            ),
            if (improved) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.successColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.celebration,
                      color: AppTheme.successColor,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Improved by $improvementPercent%!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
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

  Widget _buildMasteryColumn(String label, int percent, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.2),
            border: Border.all(color: color, width: 3),
          ),
          child: Center(
            child: Text(
              '$percent%',
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionStats() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Session Statistics',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Questions',
                  '${_questions.length}',
                  Icons.quiz,
                  AppTheme.primaryColor,
                ),
                _buildStatItem(
                  'Correct',
                  '$_correctAnswers',
                  Icons.check_circle,
                  AppTheme.successColor,
                ),
                _buildStatItem(
                  'Time',
                  _formatTime(_totalTime),
                  Icons.timer,
                  Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildResultsSummary() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Question Review',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ..._results.asMap().entries.map((entry) {
              final index = entry.key;
              final result = entry.value;
              return _buildResultItem(index + 1, result);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildResultItem(int questionNumber, QuestionResult result) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: result.isCorrect
            ? AppTheme.successColor.withValues(alpha: 0.2)
            : AppTheme.errorColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: result.isCorrect
              ? AppTheme.successColor.withValues(alpha: 0.5)
              : AppTheme.errorColor.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: result.isCorrect
                  ? AppTheme.successColor
                  : AppTheme.errorColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              result.isCorrect ? Icons.check : Icons.close,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Question $questionNumber',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            result.isCorrect ? '+1' : '0',
            style: TextStyle(
              color: result.isCorrect
                  ? AppTheme.successColor
                  : AppTheme.errorColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _practiceAgain,
            icon: const Icon(Icons.refresh),
            label: const Text('Practice Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _backToReview,
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            label: const Text(
              'Back to Review',
              style: TextStyle(color: Colors.white),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: Colors.white),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _selectAnswer(String answer) {
    if (!_showExplanation) {
      setState(() {
        _selectedAnswer = answer;
      });
    }
  }

  Future<void> _submitAnswer(Map<String, dynamic> question) async {
    if (_selectedAnswer == null) return;

    final isCorrect = _selectedAnswer == question['correctAnswer'];

    setState(() {
      if (isCorrect) _correctAnswers++;
      _showExplanation = true;
      _results.add(QuestionResult(
        questionNumber: _currentQuestionIndex + 1,
        isCorrect: isCorrect,
      ));
    });

    // Update weak spot in background
    _updateWeakSpot(isCorrect);

    // Save question to question bank
    _saveQuestion(question, isCorrect);
  }

  Future<void> _updateWeakSpot(bool isCorrect) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final scorePercentage = isCorrect ? 100.0 : 0.0;

      await _aiAnalyticsService.updateWeakSpot(
        userId: user.uid,
        subject: widget.subject,
        topic: widget.topic,
        isCorrect: isCorrect,
        scorePercentage: scorePercentage,
      );

      // Recalculate mastery
      final currentAccuracy = _correctAnswers / (_currentQuestionIndex + 1);
      _endingMastery = (_startingMastery + currentAccuracy) / 2;
    } catch (e) {
      debugPrint('Error updating weak spot: $e');
    }
  }

  Future<void> _saveQuestion(
      Map<String, dynamic> question, bool isCorrect) async {
    try {
      await _enhancementService.savePracticeQuestion(
        subject: widget.subject,
        topic: widget.topic,
        question: question['question'] ?? '',
        options: List<String>.from(question['options'] ?? []),
        correctAnswer: question['correctAnswer'] ?? '',
        explanation: question['explanation'] ?? '',
        userAnswer: _selectedAnswer ?? '',
        isCorrect: isCorrect,
      );
    } catch (e) {
      debugPrint('Error saving question: $e');
    }
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedAnswer = null;
        _showExplanation = false;
      });
    } else {
      _completeSession();
    }
  }

  void _completeSession() {
    _timer?.cancel();
    setState(() {
      _isSessionComplete = true;
      // Final mastery calculation
      final finalAccuracy = _correctAnswers / _questions.length;
      _endingMastery = (_startingMastery * 0.3) + (finalAccuracy * 0.7);
    });
  }

  void _practiceAgain() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => WeakSpotPracticeScreen(
          subject: widget.subject,
          topic: widget.topic,
          initialMastery: _endingMastery,
        ),
      ),
    );
  }

  void _backToReview() {
    // Record progress before leaving
    _recordSessionProgress();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _recordSessionProgress() async {
    try {
      await _enhancementService.recordProgress(
        subject: widget.subject,
        topic: widget.topic,
        masteryLevel: _endingMastery,
        activityType: 'practice',
        questionsAttempted: _questions.length,
        questionsCorrect: _correctAnswers,
      );
    } catch (e) {
      debugPrint('Error recording progress: $e');
    }
  }

  void _showHint(String hint) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lightbulb, color: Colors.amber),
            SizedBox(width: 8),
            Text('Hint'),
          ],
        ),
        content: Text(hint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  IconData _getCompletionIcon(int accuracy) {
    if (accuracy >= 90) return Icons.emoji_events;
    if (accuracy >= 70) return Icons.star;
    if (accuracy >= 50) return Icons.thumb_up;
    return Icons.school;
  }

  Color _getCompletionColor(int accuracy) {
    if (accuracy >= 90) return Colors.amber;
    if (accuracy >= 70) return AppTheme.successColor;
    if (accuracy >= 50) return AppTheme.primaryColor;
    return Colors.orange;
  }

  String _getCompletionTitle(int accuracy) {
    if (accuracy >= 90) return 'Excellent Work!';
    if (accuracy >= 70) return 'Great Job!';
    if (accuracy >= 50) return 'Good Effort!';
    return 'Keep Practicing!';
  }
}

class QuestionResult {
  QuestionResult({
    required this.questionNumber,
    required this.isCorrect,
  });

  final int questionNumber;
  final bool isCorrect;
}
