// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/animations/animated_card.dart';
import '../../../widgets/ui/glass_card.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/practice_mode_service.dart';
import '../../../models/enhanced_battle.dart';
import '../../practice/practice_session_screen.dart';

class PracticeHomeScreen extends StatefulWidget {
  const PracticeHomeScreen({super.key});

  @override
  State<PracticeHomeScreen> createState() => _PracticeHomeScreenState();
}

class _PracticeHomeScreenState extends State<PracticeHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
            'Practice Mode',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          backgroundColor: AppTheme.primaryColor),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Practice Sessions',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildPracticeCard(
                    title: 'Quick Practice',
                    subtitle: '5-10 questions',
                    icon: Icons.flash_on,
                    color: Colors.orange,
                    onTap: () => _startQuickPractice(),
                  ),
                  _buildPracticeCard(
                    title: 'Focused Practice',
                    subtitle: 'Specific topics',
                    icon: Icons.track_changes,
                    color: Colors.blue,
                    onTap: () => _startFocusedPractice(),
                  ),
                  _buildPracticeCard(
                    title: 'Speed Practice',
                    subtitle: 'Time-based',
                    icon: Icons.timer,
                    color: Colors.green,
                    onTap: () => _startSpeedPractice(),
                  ),
                  _buildPracticeCard(
                    title: 'Review Practice',
                    subtitle: 'Failed questions',
                    icon: Icons.refresh,
                    color: Colors.purple,
                    onTap: () => _startReviewPractice(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AnimatedCard(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
              color: color,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _startQuickPractice() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start practice')),
      );
      return;
    }

    // Create a quick practice session with 10 questions
    final session = _createPracticeSession(
      userId: authProvider.user!.id,
      questionCount: 10,
      isTimed: false,
      difficulty: BattleDifficulty.medium,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PracticeSessionScreen(session: session),
      ),
    );
  }

  void _startFocusedPractice() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start practice')),
      );
      return;
    }

    // Show difficulty and topic selection
    _showFocusedPracticeDialog(authProvider.user!.id);
  }

  void _startSpeedPractice() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start practice')),
      );
      return;
    }

    // Create a timed practice session
    final session = _createPracticeSession(
      userId: authProvider.user!.id,
      questionCount: 20,
      isTimed: true,
      timeLimit: 900, // 15 minutes in seconds
      difficulty: BattleDifficulty.hard,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PracticeSessionScreen(session: session),
      ),
    );
  }

  void _startReviewPractice() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start practice')),
      );
      return;
    }

    // Create a review practice session
    final session = _createPracticeSession(
      userId: authProvider.user!.id,
      questionCount: 15,
      isTimed: false,
      difficulty: BattleDifficulty.medium,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PracticeSessionScreen(session: session),
      ),
    );
  }

  PracticeSession _createPracticeSession({
    required String userId,
    required int questionCount,
    required bool isTimed,
    int? timeLimit,
    required BattleDifficulty difficulty,
  }) {
    // Generate sample questions for practice
    final List<BattleQuestion> questions = List.generate(
      questionCount,
      (index) => BattleQuestion(
        id: 'q_${DateTime.now().millisecondsSinceEpoch}_$index',
        question:
            'Practice Question ${index + 1}: What is ${(index + 1) * 2} + ${(index + 1) * 3}?',
        options: [
          '${(index + 1) * 5}',
          '${(index + 1) * 4}',
          '${(index + 1) * 6}',
          '${(index + 1) * 7}',
        ],
        correctAnswer: '${(index + 1) * 5}',
        explanation:
            'The answer is ${(index + 1) * 2} + ${(index + 1) * 3} = ${(index + 1) * 5}',
        subject: 'Mathematics',
        difficulty: difficulty,
        timeLimit: 30,
        points: 10,
        hint: 'Try adding the numbers together',
      ),
    );

    return PracticeSession(
      id: 'session_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      materialIds: [],
      questions: questions,
      difficulty: difficulty,
      isTimed: isTimed,
      timeLimit: timeLimit,
      showHints: true,
      showExplanations: true,
      currentQuestionIndex: 0,
      answers: [],
      startTime: DateTime.now(),
      status: PracticeStatus.active,
    );
  }

  void _showFocusedPracticeDialog(String userId) {
    BattleDifficulty selectedDifficulty = BattleDifficulty.medium;
    int questionCount = 15;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Configure Practice'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Select Difficulty:'),
                const SizedBox(height: 8),
                SegmentedButton<BattleDifficulty>(
                  segments: const [
                    ButtonSegment(
                      value: BattleDifficulty.easy,
                      label: Text('Easy'),
                      icon: Icon(Icons.looks_one),
                    ),
                    ButtonSegment(
                      value: BattleDifficulty.medium,
                      label: Text('Medium'),
                      icon: Icon(Icons.looks_two),
                    ),
                    ButtonSegment(
                      value: BattleDifficulty.hard,
                      label: Text('Hard'),
                      icon: Icon(Icons.looks_3),
                    ),
                  ],
                  selected: {selectedDifficulty},
                  onSelectionChanged: (Set<BattleDifficulty> newSelection) {
                    setState(() {
                      selectedDifficulty = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 16),
                Text('Number of Questions: $questionCount'),
                Slider(
                  value: questionCount.toDouble(),
                  min: 5,
                  max: 30,
                  divisions: 5,
                  label: questionCount.toString(),
                  onChanged: (value) {
                    setState(() {
                      questionCount = value.round();
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                final session = _createPracticeSession(
                  userId: userId,
                  questionCount: questionCount,
                  isTimed: false,
                  difficulty: selectedDifficulty,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        PracticeSessionScreen(session: session),
                  ),
                );
              },
              child: const Text('Start'),
            ),
          ],
        ),
      ),
    );
  }
}
