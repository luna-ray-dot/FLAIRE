import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/practice/practice_models.dart';
import '../../../models/enhanced_battle.dart';
import '../../../services/battle/battle_practice_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ui/glass_card.dart';
import '../../../widgets/animations/animated_card.dart';
import 'battle_practice_session_screen.dart';
import 'practice_stats_screen.dart';
import 'practice_history_screen.dart';

class BattlePracticeHomeScreen extends StatefulWidget {
  const BattlePracticeHomeScreen({super.key});

  @override
  State<BattlePracticeHomeScreen> createState() =>
      _BattlePracticeHomeScreenState();
}

class _BattlePracticeHomeScreenState extends State<BattlePracticeHomeScreen>
    with SingleTickerProviderStateMixin {
  final BattlePracticeService _practiceService = BattlePracticeService();
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  bool _isLoading = false;
  PracticeStats? _stats;
  List<BattlePracticeSession> _recentSessions = [];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _practiceService.getPracticeStats();
      final sessions = await _practiceService.getRecentSessions(limit: 5);

      if (mounted) {
        setState(() {
          _stats = stats;
          _recentSessions = sessions;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        children: [
          // Gradient background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.1),
                  theme.colorScheme.secondary.withValues(alpha: 0.1),
                  theme.colorScheme.tertiary.withValues(alpha: 0.1),
                ],
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: CustomScrollView(
              slivers: [
                // App Bar
                SliverAppBar(
                  expandedHeight: 120,
                  floating: true,
                  pinned: true,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      'Battle Practice',
                      style: glassTextStyle(
                        theme.textTheme.titleLarge!,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    centerTitle: true,
                  ),
                  actions: [
                    IconButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PracticeStatsScreen(),
                        ),
                      ),
                      icon: Icon(Icons.bar_chart,
                          color: theme.colorScheme.onSurface),
                      tooltip: 'View Stats',
                    ),
                    IconButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PracticeHistoryScreen(),
                        ),
                      ),
                      icon: Icon(Icons.history,
                          color: theme.colorScheme.onSurface),
                      tooltip: 'History',
                    ),
                  ],
                ),

                // Stats Overview
                if (_stats != null)
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _buildStatsOverview(),
                      ),
                    ),
                  ),

                // Practice Modes Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Text(
                      'Practice Modes',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // Practice Modes Grid
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    delegate: SliverChildListDelegate([
                      _buildPracticeModeCard(PracticeModeType.aiDuel),
                      _buildPracticeModeCard(PracticeModeType.timeAttack),
                      _buildPracticeModeCard(PracticeModeType.weaknessTrainer),
                      _buildPracticeModeCard(PracticeModeType.mockBattle),
                      _buildPracticeModeCard(PracticeModeType.skillBuilder),
                      _buildPracticeModeCard(PracticeModeType.endurance),
                    ]),
                  ),
                ),

                // Recent Sessions Header
                if (_recentSessions.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Sessions',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PracticeHistoryScreen(),
                              ),
                            ),
                            child: const Text('See All'),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Recent Sessions List
                if (_recentSessions.isNotEmpty)
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: _buildRecentSessionCard(_recentSessions[index]),
                      ),
                      childCount: _recentSessions.length,
                    ),
                  ),

                // Bottom padding
                const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
              ],
            ),
          ),

          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Loading...',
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

  Widget _buildStatsOverview() {
    final theme = Theme.of(context);
    final stats = _stats!;

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Your Progress',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department,
                          size: 16, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text(
                        '${stats.currentDailyStreak} day streak',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatItem(
                  icon: Icons.quiz,
                  label: 'Questions',
                  value: '${stats.totalQuestions}',
                  color: Colors.blue,
                ),
                _buildStatItem(
                  icon: Icons.check_circle,
                  label: 'Accuracy',
                  value: '${(stats.averageAccuracy * 100).toStringAsFixed(0)}%',
                  color: Colors.green,
                ),
                _buildStatItem(
                  icon: Icons.timer,
                  label: 'Time',
                  value: stats.formattedTotalTime,
                  color: Colors.orange,
                ),
                _buildStatItem(
                  icon: Icons.emoji_events,
                  label: 'Best Streak',
                  value: '${stats.longestStreak}',
                  color: Colors.purple,
                ),
              ],
            ),

            // Weekly progress bar
            if (stats.weeklyProgress.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'This Week',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: Row(
                  children: stats.weeklyProgress.map((day) {
                    final maxQuestions = stats.weeklyProgress
                        .map((d) => d.questionsAnswered)
                        .reduce((a, b) => a > b ? a : b);
                    final height = maxQuestions > 0
                        ? (day.questionsAnswered / maxQuestions * 40)
                            .clamp(4.0, 40.0)
                        : 4.0;
                    final isToday = day.date.day == DateTime.now().day;

                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            width: 24,
                            height: height,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? AppTheme.primaryColor
                                  : AppTheme.primaryColor
                                      .withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _getDayLabel(day.date),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: isToday ? FontWeight.bold : null,
                              color: isToday
                                  ? AppTheme.primaryColor
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getDayLabel(DateTime date) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return days[date.weekday - 1];
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPracticeModeCard(PracticeModeType mode) {
    final theme = Theme.of(context);
    final modeStats = _stats?.modeStats[mode];

    return AnimatedCard(
      onTap: () => _showModeConfigDialog(mode),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              mode.color.withValues(alpha: 0.15),
              mode.color.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: mode.color.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Stack(
          children: [
            // Background icon
            Positioned(
              right: -20,
              bottom: -20,
              child: Icon(
                mode.icon,
                size: 100,
                color: mode.color.withValues(alpha: 0.1),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: mode.color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      mode.icon,
                      color: mode.color,
                      size: 28,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    mode.displayName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mode.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Mode stats badge
                  if (modeStats != null && modeStats.sessionsPlayed > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${modeStats.sessionsPlayed} plays • ${(modeStats.accuracy * 100).toStringAsFixed(0)}%',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSessionCard(BattlePracticeSession session) {
    final theme = Theme.of(context);
    final mode = session.mode;

    return GlassCard(
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: mode.color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(mode.icon, color: mode.color, size: 24),
        ),
        title: Text(
          mode.displayName,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${session.correctAnswers}/${session.questionResults.length} correct • ${_formatDuration(session.duration)}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color:
                    _getAccuracyColor(session.accuracy).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${(session.accuracy * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _getAccuracyColor(session.accuracy),
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTimeAgo(session.startTime),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
        onTap: () {
          if (session.isActive || session.isPaused) {
            // Resume session
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    BattlePracticeSessionScreen(sessionId: session.id),
              ),
            );
          }
        },
      ),
    );
  }

  Color _getAccuracyColor(double accuracy) {
    if (accuracy >= 0.8) return Colors.green;
    if (accuracy >= 0.6) return Colors.orange;
    return Colors.red;
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
    }
    if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds.remainder(60)}s';
    }
    return '${duration.inSeconds}s';
  }

  String _formatTimeAgo(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    }
    if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    }
    if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ago';
    }
    return 'Just now';
  }

  void _showModeConfigDialog(PracticeModeType mode) {
    BattleDifficulty selectedDifficulty = BattleDifficulty.medium;
    AIOpponentPersonality selectedAI = AIOpponentPersonality.rival;
    int questionCount = mode.defaultQuestionCount;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final theme = Theme.of(context);

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.1),
                  theme.colorScheme.surface,
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: mode.color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(mode.icon, color: mode.color, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mode.displayName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              mode.description,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // AI Opponent selector (for AI Duel mode)
                  if (mode == PracticeModeType.aiDuel) ...[
                    Text(
                      'Choose Your Opponent',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 100,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: AIOpponentPersonality.values.map((ai) {
                          final isSelected = ai == selectedAI;
                          return GestureDetector(
                            onTap: () => setDialogState(() => selectedAI = ai),
                            child: Container(
                              width: 90,
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? mode.color.withValues(alpha: 0.2)
                                    : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? mode.color
                                      : theme.colorScheme.outline
                                          .withValues(alpha: 0.2),
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(ai.avatar,
                                      style: const TextStyle(fontSize: 24)),
                                  const SizedBox(height: 4),
                                  Text(
                                    ai.displayName,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight:
                                          isSelected ? FontWeight.bold : null,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Difficulty selector
                  Text(
                    'Difficulty',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<BattleDifficulty>(
                    segments: const [
                      ButtonSegment(
                        value: BattleDifficulty.easy,
                        label: Text('Easy'),
                        icon: Icon(Icons.sentiment_satisfied),
                      ),
                      ButtonSegment(
                        value: BattleDifficulty.medium,
                        label: Text('Medium'),
                        icon: Icon(Icons.sentiment_neutral),
                      ),
                      ButtonSegment(
                        value: BattleDifficulty.hard,
                        label: Text('Hard'),
                        icon: Icon(Icons.sentiment_very_dissatisfied),
                      ),
                    ],
                    selected: {selectedDifficulty},
                    onSelectionChanged: (selection) {
                      setDialogState(
                          () => selectedDifficulty = selection.first);
                    },
                  ),

                  const SizedBox(height: 20),

                  // Question count slider
                  Text(
                    'Questions: $questionCount',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Slider(
                    value: questionCount.toDouble(),
                    min: 5,
                    max: mode == PracticeModeType.endurance ? 100 : 50,
                    divisions: mode == PracticeModeType.endurance ? 19 : 9,
                    label: questionCount.toString(),
                    onChanged: (value) {
                      setDialogState(() => questionCount = value.round());
                    },
                  ),

                  const SizedBox(height: 24),

                  // Start button
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _startPracticeSession(
                        mode: mode,
                        difficulty: selectedDifficulty,
                        questionCount: questionCount,
                        aiOpponent:
                            mode == PracticeModeType.aiDuel ? selectedAI : null,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: mode.color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(mode.icon),
                        const SizedBox(width: 8),
                        Text(
                          'Start ${mode.displayName}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _startPracticeSession({
    required PracticeModeType mode,
    required BattleDifficulty difficulty,
    required int questionCount,
    AIOpponentPersonality? aiOpponent,
  }) async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start practice')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final session = await _practiceService.createPracticeSession(
        mode: mode,
        difficulty: difficulty,
        questionCount: questionCount,
        aiOpponent: aiOpponent,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BattlePracticeSessionScreen(sessionId: session.id),
          ),
        ).then((_) => _loadData()); // Refresh stats after returning
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}
