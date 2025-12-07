// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/animations/animated_card.dart';
import '../../../widgets/ui/glass_card.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/practice_mode_service.dart';
import '../../../services/study_materials_service.dart';
import '../../../models/enhanced_battle.dart';
import '../../ai_tutor/practice_session_screen.dart';

class PracticeHomeScreen extends StatefulWidget {
  const PracticeHomeScreen({super.key});

  @override
  State<PracticeHomeScreen> createState() => _PracticeHomeScreenState();
}

class _PracticeHomeScreenState extends State<PracticeHomeScreen> {
  final PracticeModeService _practiceService = PracticeModeService();
  final StudyMaterialsService _materialsService = StudyMaterialsService();
  bool _isLoading = false;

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
      body: Stack(
        children: [
          Padding(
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
                const SizedBox(height: 8),
                Text(
                  'Practice with AI-generated questions from your study materials',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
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
                        subtitle: '10 AI questions',
                        icon: Icons.flash_on,
                        color: Colors.orange,
                        onTap: () => _startQuickPractice(),
                      ),
                      _buildPracticeCard(
                        title: 'Focused Practice',
                        subtitle: 'Custom difficulty',
                        icon: Icons.track_changes,
                        color: Colors.blue,
                        onTap: () => _startFocusedPractice(),
                      ),
                      _buildPracticeCard(
                        title: 'Speed Practice',
                        subtitle: '15 min challenge',
                        icon: Icons.timer,
                        color: Colors.green,
                        onTap: () => _startSpeedPractice(),
                      ),
                      _buildPracticeCard(
                        title: 'Review Practice',
                        subtitle: 'Review failed',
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
          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.5),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Generating AI questions...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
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
      onTap: _isLoading ? () {} : onTap,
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

    setState(() => _isLoading = true);

    try {
      // Get covered materials to generate real questions
      final materials = await _materialsService.getCoveredMaterials();

      if (materials.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No study materials found. Please upload some documents first.'),
            ),
          );
          setState(() => _isLoading = false);
        }
        return;
      }

      // Create a real practice session with AI-generated questions
      final session = await _practiceService.createPracticeSession(
        materialIds: materials.map((m) => m.id).take(3).toList(),
        questionCount: 10,
        difficulty: BattleDifficulty.medium,
        isTimed: false,
        timeLimit: null,
        showHints: true,
        showExplanations: true,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeSessionScreen(session: session),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting practice: $e')),
        );
      }
    }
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
    _showFocusedPracticeDialog();
  }

  void _startSpeedPractice() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start practice')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Get covered materials
      final materials = await _materialsService.getCoveredMaterials();

      if (materials.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No study materials found. Please upload some documents first.'),
            ),
          );
          setState(() => _isLoading = false);
        }
        return;
      }

      // Create a timed practice session
      final session = await _practiceService.createPracticeSession(
        materialIds: materials.map((m) => m.id).take(5).toList(),
        questionCount: 20,
        difficulty: BattleDifficulty.hard,
        isTimed: true,
        timeLimit: 900, // 15 minutes
        showHints: false, // No hints in speed mode
        showExplanations: true,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeSessionScreen(session: session),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting practice: $e')),
        );
      }
    }
  }

  void _startReviewPractice() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start practice')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Get covered materials for review
      final materials = await _materialsService.getCoveredMaterials();

      if (materials.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No study materials found. Please upload some documents first.'),
            ),
          );
          setState(() => _isLoading = false);
        }
        return;
      }

      // Create a review practice session
      final session = await _practiceService.createPracticeSession(
        materialIds: materials.map((m) => m.id).toList(),
        questionCount: 15,
        difficulty: BattleDifficulty.medium,
        isTimed: false,
        timeLimit: null,
        showHints: true,
        showExplanations: true,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeSessionScreen(session: session),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting practice: $e')),
        );
      }
    }
  }

  void _showFocusedPracticeDialog() {
    BattleDifficulty selectedDifficulty = BattleDifficulty.medium;
    int questionCount = 15;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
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
                    setDialogState(() {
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
                    setDialogState(() {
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
              onPressed: () async {
                Navigator.pop(context);
                await _startFocusedPracticeSession(
                  difficulty: selectedDifficulty,
                  questionCount: questionCount,
                );
              },
              child: const Text('Start'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startFocusedPracticeSession({
    required BattleDifficulty difficulty,
    required int questionCount,
  }) async {
    setState(() => _isLoading = true);

    try {
      final materials = await _materialsService.getCoveredMaterials();

      if (materials.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No study materials found. Please upload some documents first.'),
            ),
          );
          setState(() => _isLoading = false);
        }
        return;
      }

      final session = await _practiceService.createPracticeSession(
        materialIds: materials.map((m) => m.id).take(3).toList(),
        questionCount: questionCount,
        difficulty: difficulty,
        isTimed: false,
        timeLimit: null,
        showHints: true,
        showExplanations: true,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeSessionScreen(session: session),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting practice: $e')),
        );
      }
    }
  }
}
