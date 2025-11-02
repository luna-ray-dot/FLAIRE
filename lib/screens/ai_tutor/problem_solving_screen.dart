import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../models/enhanced_battle.dart';
import '../../widgets/common/loading_button.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/theme_helper.dart';
// glass_card already imported above; duplicate removed

class ProblemSolvingScreen extends StatefulWidget {
  const ProblemSolvingScreen({super.key});

  @override
  State<ProblemSolvingScreen> createState() => _ProblemSolvingScreenState();
}

class _ProblemSolvingScreenState extends State<ProblemSolvingScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _problemController = TextEditingController();
  final TextEditingController _solutionController = TextEditingController();

  String _selectedSubject = 'Mathematics';
  String _selectedDifficulty = 'Medium';
  BattleDifficulty _currentDifficulty = BattleDifficulty.medium;
  bool _isGenerating = false;
  bool _isSolving = false;

  List<Map<String, dynamic>> _generatedProblems = [];
  Map<String, dynamic>? _currentSolution;
  List<String> _solutionSteps = [];

  final List<String> _subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'Computer Science',
  ];

  final List<String> _difficulties = [
    'Easy',
    'Medium',
    'Hard',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _problemController.dispose();
    _solutionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          'AI Problem Solver',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: context.overlayTextColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        backgroundColor: AppTheme.primaryColor,
        bottom: TabBar(
          controller: _tabController,
          labelColor: context.overlayTextColor,
          unselectedLabelColor: context.overlayTextColor.withValues(alpha: 0.7),
          indicatorColor: context.overlayTextColor,
          tabs: const [
            Tab(text: 'Generate'),
            Tab(text: 'Solve'),
            Tab(text: 'Practice'),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildGenerateTab(),
            _buildSolveTab(),
            _buildPracticeTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader('Generate Problems'),
          const SizedBox(height: AppTheme.spacingXL),
          _buildProblemSettings(),
          const SizedBox(height: AppTheme.spacingXL),
          _buildGeneratedProblems(),
        ],
      ),
    );
  }

  Widget _buildSolveTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader('Solve Problems'),
          const SizedBox(height: AppTheme.spacingXL),
          _buildProblemInput(),
          const SizedBox(height: AppTheme.spacingXL),
          if (_currentSolution != null) _buildSolutionDisplay(),
        ],
      ),
    );
  }

  Widget _buildPracticeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader('Practice Problems'),
          const SizedBox(height: AppTheme.spacingXL),
          _buildPracticeSettings(),
          const SizedBox(height: AppTheme.spacingXL),
          _buildPracticeProblems(),
        ],
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: ResponsiveTypography.headline1(context).copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          'Use AI to generate, solve, and practice problems in your chosen subject',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: context.textSecondary,
              ),
        ),
      ],
    );
  }

  Widget _buildProblemSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Problem Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                    items: _subjects.map((subject) {
                      return DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSubject = value!;
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedDifficulty,
                    decoration: const InputDecoration(
                      labelText: 'Difficulty',
                      border: OutlineInputBorder(),
                    ),
                    items: _difficulties.map((difficulty) {
                      return DropdownMenuItem(
                        value: difficulty,
                        child: Text(difficulty),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedDifficulty = value!;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            LoadingButton(
              onPressed: _isGenerating ? null : _generateProblems,
              isLoading: _isGenerating,
              text: 'Generate Problems',
              backgroundColor: AppTheme.primaryColor,
              fullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneratedProblems() {
    if (_generatedProblems.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Column(
            children: [
              Icon(
                Icons.quiz,
                size: 64,
                color: context.textSecondary,
              ),
              const SizedBox(height: AppTheme.spacingM),
              Text(
                'No problems generated yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingS),
              Text(
                'Click "Generate Problems" to create practice problems',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Generated Problems',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppTheme.spacingM),
        ..._generatedProblems.asMap().entries.map((entry) {
          final index = entry.key;
          final problem = entry.value;
          return _buildProblemCard(problem, index);
        }),
      ],
    );
  }

  Widget _buildProblemCard(Map<String, dynamic> problem, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryColor,
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: context.onPrimaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        problem['title'] ?? 'Problem ${index + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${problem['subject']} • ${problem['difficulty']}',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _solveProblem(problem),
                  icon: const Icon(Icons.psychology),
                  tooltip: 'Solve with AI',
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              problem['description'] ?? 'No description available',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _solveProblem(problem),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      side: const BorderSide(color: AppTheme.primaryColor),
                    ),
                    child: const Text('Solve'),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _addToPractice(problem),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                    ),
                    child: const Text('Practice'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProblemInput() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter Your Problem',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            TextFormField(
              controller: _problemController,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Problem Statement',
                hintText: 'Enter your problem here...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            LoadingButton(
              onPressed: _isSolving ? null : _solveCustomProblem,
              isLoading: _isSolving,
              text: 'Solve Problem',
              backgroundColor: AppTheme.primaryColor,
              fullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSolutionDisplay() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Solution',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTheme.spacingM),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
                border: Border.all(
                    color: AppTheme.successColor.withValues(alpha: 0.3)),
              ),
              child: Text(
                _currentSolution?['answer'] ?? 'No solution available',
                style: const TextStyle(fontSize: 14),
              ),
            ),
            if (_solutionSteps.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spacingM),
              Text(
                'Solution Steps',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: AppTheme.spacingS),
              ..._solutionSteps.asMap().entries.map((entry) {
                final index = entry.key;
                final step = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: context.onPrimaryColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingM),
                      Expanded(
                        child: Text(
                          step,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Practice Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                    items: _subjects.map((subject) {
                      return DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSubject = value!;
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedDifficulty,
                    decoration: const InputDecoration(
                      labelText: 'Difficulty',
                      border: OutlineInputBorder(),
                    ),
                    items: _difficulties.map((difficulty) {
                      return DropdownMenuItem(
                        value: difficulty,
                        child: Text(difficulty),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedDifficulty = value!;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            LoadingButton(
              onPressed: _isGenerating ? null : _generatePracticeProblems,
              isLoading: _isGenerating,
              text: 'Generate Practice Set',
              backgroundColor: AppTheme.primaryColor,
              fullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeProblems() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          children: [
            Icon(
              Icons.fitness_center,
              size: 64,
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'Practice Mode',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Choose your practice session type',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingL),
            _buildPracticeOptions(),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeOptions() {
    return Column(
      children: [
        _buildPracticeOption(
          icon: Icons.quiz,
          title: 'Quick Practice',
          subtitle: '5-10 random problems',
          onTap: () => _startQuickPractice(),
        ),
        const SizedBox(height: AppTheme.spacingM),
        _buildPracticeOption(
          icon: Icons.timer,
          title: 'Timed Challenge',
          subtitle: 'Solve as many as possible in 10 minutes',
          onTap: () => _startTimedChallenge(),
        ),
        const SizedBox(height: AppTheme.spacingM),
        _buildPracticeOption(
          icon: Icons.trending_up,
          title: 'Difficulty Progression',
          subtitle: 'Start easy and work your way up',
          onTap: () => _startDifficultyProgression(),
        ),
        const SizedBox(height: AppTheme.spacingM),
        _buildPracticeOption(
          icon: Icons.category,
          title: 'Topic Focus',
          subtitle: 'Practice specific problem types',
          onTap: () => _startTopicFocus(),
        ),
      ],
    );
  }

  Widget _buildPracticeOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).primaryColor,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: onTap,
      ),
    );
  }

  void _startQuickPractice() {
    _showPracticeDialog(
      title: 'Quick Practice',
      description: 'Solve 5-10 random problems at your current level',
      questionCount: 8,
      timeLimit: null,
      difficulty: _currentDifficulty,
    );
  }

  void _startTimedChallenge() {
    _showPracticeDialog(
      title: 'Timed Challenge',
      description: 'Solve as many problems as possible in 10 minutes',
      questionCount: null,
      timeLimit: 600, // 10 minutes in seconds
      difficulty: _currentDifficulty,
    );
  }

  void _startDifficultyProgression() {
    _showPracticeDialog(
      title: 'Difficulty Progression',
      description: 'Start with easy problems and work your way up',
      questionCount: 15,
      timeLimit: null,
      difficulty: BattleDifficulty.easy,
      isProgressive: true,
    );
  }

  void _startTopicFocus() {
    _showTopicSelectionDialog();
  }

  void _showPracticeDialog({
    required String title,
    required String description,
    required int? questionCount,
    required int? timeLimit,
    required BattleDifficulty difficulty,
    bool isProgressive = false,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(description),
            const SizedBox(height: 16),
            if (questionCount != null) Text('Questions: $questionCount'),
            if (timeLimit != null)
              Text('Time Limit: ${timeLimit ~/ 60} minutes'),
            Text('Difficulty: ${difficulty.name.toUpperCase()}'),
            if (isProgressive) const Text('Progressive difficulty enabled'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _startPracticeSession(
                questionCount: questionCount,
                timeLimit: timeLimit,
                difficulty: difficulty,
                isProgressive: isProgressive,
              );
            },
            child: const Text('Start Practice'),
          ),
        ],
      ),
    );
  }

  void _showTopicSelectionDialog() {
    final topics = [
      'Algebra',
      'Geometry',
      'Calculus',
      'Statistics',
      'Trigonometry',
      'Linear Algebra',
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Topic'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: topics.length,
            itemBuilder: (context, index) {
              final topic = topics[index];
              return ListTile(
                title: Text(topic),
                onTap: () {
                  Navigator.of(context).pop();
                  _startTopicPractice(topic);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _startTopicPractice(String topic) {
    _showPracticeDialog(
      title: 'Topic Practice: $topic',
      description: 'Practice problems focused on $topic',
      questionCount: 10,
      timeLimit: null,
      difficulty: _currentDifficulty,
    );
  }

  void _startPracticeSession({
    required int? questionCount,
    required int? timeLimit,
    required BattleDifficulty difficulty,
    bool isProgressive = false,
  }) {
    // Navigate to practice session screen
    Navigator.of(context).pushNamed('/practice-session', arguments: {
      'questionCount': questionCount,
      'timeLimit': timeLimit,
      'difficulty': difficulty,
      'isProgressive': isProgressive,
      'mode': 'problem_solving',
    });
  }

  Future<void> _generateProblems() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      // Simulate AI problem generation
      await Future.delayed(const Duration(seconds: 2));

      setState(() {
        _generatedProblems = [
          {
            'title': 'Quadratic Equation',
            'description': 'Solve the quadratic equation: x² - 5x + 6 = 0',
            'subject': _selectedSubject,
            'difficulty': _selectedDifficulty,
            'type': 'algebra',
          },
          {
            'title': 'Derivative Problem',
            'description': 'Find the derivative of f(x) = 3x³ - 2x² + 5x - 1',
            'subject': _selectedSubject,
            'difficulty': _selectedDifficulty,
            'type': 'calculus',
          },
          {
            'title': 'Integration Problem',
            'description': 'Evaluate the integral: ∫(2x + 3)dx from 0 to 2',
            'subject': _selectedSubject,
            'difficulty': _selectedDifficulty,
            'type': 'calculus',
          },
        ];
      });
    } catch (e) {
      _showErrorSnackBar('Error generating problems: $e');
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  Future<void> _solveProblem(Map<String, dynamic> problem) async {
    setState(() {
      _isSolving = true;
    });

    try {
      // Simulate AI problem solving
      await Future.delayed(const Duration(seconds: 2));

      setState(() {
        _currentSolution = {
          'answer':
              'The solution to this problem involves applying mathematical principles...',
          'confidence': 0.85,
        };
        _solutionSteps = [
          'Identify the type of problem',
          'Apply the appropriate formula or method',
          'Solve step by step',
          'Verify the answer',
        ];
      });
    } catch (e) {
      _showErrorSnackBar('Error solving problem: $e');
    } finally {
      setState(() {
        _isSolving = false;
      });
    }
  }

  Future<void> _solveCustomProblem() async {
    if (_problemController.text.trim().isEmpty) {
      _showErrorSnackBar('Please enter a problem to solve');
      return;
    }

    setState(() {
      _isSolving = true;
    });

    try {
      // Simulate AI problem solving
      await Future.delayed(const Duration(seconds: 2));

      setState(() {
        _currentSolution = {
          'answer':
              'Based on your problem: "${_problemController.text}", here is the solution...',
          'confidence': 0.90,
        };
        _solutionSteps = [
          'Analyze the problem statement',
          'Identify key information and variables',
          'Choose the appropriate solving method',
          'Work through the solution step by step',
          'Provide the final answer with explanation',
        ];
      });
    } catch (e) {
      _showErrorSnackBar('Error solving problem: $e');
    } finally {
      setState(() {
        _isSolving = false;
      });
    }
  }

  Future<void> _addToPractice(Map<String, dynamic> problem) async {
    // Add problem to practice list
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added "${problem['title']}" to practice list'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  Future<void> _generatePracticeProblems() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      // Simulate practice problem generation
      await Future.delayed(const Duration(seconds: 2));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Practice problems generated successfully!'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      _showErrorSnackBar('Error generating practice problems: $e');
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }
}
