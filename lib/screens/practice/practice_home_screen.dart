import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../models/enhanced_battle.dart';
import '../../models/study_material.dart';
import '../ai_tutor/practice_session_screen.dart';
import '../../services/practice_mode_service.dart' show PracticeSession;
import 'practice_history_screen.dart';
import 'practice_stats_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class PracticeHomeScreen extends StatefulWidget {
  const PracticeHomeScreen({super.key});

  @override
  State<PracticeHomeScreen> createState() => _PracticeHomeScreenState();
}

class _PracticeHomeScreenState extends State<PracticeHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnhancedBattleProvider>().loadCoveredMaterials();
      context.read<EnhancedBattleProvider>().loadPracticeSessions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Practice Mode',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PracticeHistoryScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PracticeStatsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Consumer<EnhancedBattleProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickStartCard(provider),
                  const SizedBox(height: 20),
                  _buildMaterialsSection(provider),
                  const SizedBox(height: 20),
                  _buildRecentSessionsSection(provider),
                  const SizedBox(height: 20),
                  _buildStatsSection(provider),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuickStartCard(EnhancedBattleProvider provider) {
    return Card(
      elevation: 4,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [Colors.deepPurple, Colors.purple],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Practice',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Start practicing with your covered materials',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: provider.coveredMaterials.isNotEmpty
                  ? () => _showQuickStartDialog(provider)
                  : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Practice'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.deepPurple,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMaterialsSection(EnhancedBattleProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your Study Materials',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (provider.coveredMaterials.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.library_books,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No covered materials yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Upload and mark materials as covered to start practicing',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: provider.coveredMaterials.length,
            itemBuilder: (context, index) {
              final material = provider.coveredMaterials[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepPurple,
                    child: Text(
                      material.subject.substring(0, 1).toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(material.name),
                  subtitle: Text(
                      '${material.subject} • ${material.stats.totalQuestions} questions'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () =>
                            _startPracticeWithMaterial(provider, material),
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => _showMaterialInfo(material),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildRecentSessionsSection(EnhancedBattleProvider provider) {
    final recentSessions = provider.practiceSessions.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Sessions',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PracticeHistoryScreen(),
                  ),
                );
              },
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (recentSessions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.quiz,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No practice sessions yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start your first practice session to see your progress here',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentSessions.length,
            itemBuilder: (context, index) {
              final session = recentSessions[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        session.isComplete ? Colors.green : Colors.orange,
                    child: Icon(
                      session.isComplete ? Icons.check : Icons.play_arrow,
                      color: Colors.white,
                    ),
                  ),
                  title: Text('Practice Session ${index + 1}'),
                  subtitle: Text(
                    session.isComplete
                        ? 'Completed • ${session.result?.percentage.toStringAsFixed(1)}%'
                        : 'In Progress • ${session.progress}/${session.totalQuestions}',
                  ),
                  trailing: session.isComplete
                      ? IconButton(
                          icon: const Icon(Icons.visibility),
                          onPressed: () => _viewSessionResults(session),
                        )
                      : IconButton(
                          icon: const Icon(Icons.play_arrow),
                          onPressed: () => _continueSession(provider, session),
                        ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildStatsSection(EnhancedBattleProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your Progress',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Sessions',
                provider.practiceSessions.length.toString(),
                Icons.quiz,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Materials',
                provider.coveredMaterials.length.toString(),
                Icons.library_books,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Questions',
                provider.practiceSessions
                    .where((s) => s.isComplete)
                    .fold(0, (sum, s) => sum + s.totalQuestions)
                    .toString(),
                Icons.help_outline,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Accuracy',
                provider.practiceSessions
                        .where((s) => s.isComplete && s.result != null)
                        .isNotEmpty
                    ? '${(provider.practiceSessions.where((s) => s.isComplete && s.result != null).map((s) => s.result!.percentage).reduce((a, b) => a + b) / provider.practiceSessions.where((s) => s.isComplete && s.result != null).length).toStringAsFixed(1)}%'
                    : '0%',
                Icons.track_changes,
                Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickStartDialog(EnhancedBattleProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quick Practice'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Choose your practice settings:'),
            const SizedBox(height: 16),
            // Add quick start options here
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _startQuickPractice(provider);
              },
              child: const Text('Start with Default Settings'),
            ),
          ],
        ),
      ),
    );
  }

  void _startQuickPractice(EnhancedBattleProvider provider) {
    if (provider.coveredMaterials.isEmpty) return;

    final materialIds = provider.coveredMaterials.map((m) => m.id).toList();

    provider
        .createPracticeSession(
      materialIds: materialIds,
      questionCount: 10,
      difficulty: BattleDifficulty.medium,
      isTimed: true,
      timeLimit: 300, // 5 minutes
      showHints: true,
      showExplanations: true,
    )
        .then((error) {
      if (!mounted) return;
      if (error == null && provider.currentPracticeSession != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeSessionScreen(
              session: provider.currentPracticeSession!,
            ),
          ),
        );
      } else if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    });
  }

  void _startPracticeWithMaterial(
      EnhancedBattleProvider provider, StudyMaterial material) {
    provider.createPracticeSession(
      materialIds: [material.id],
      questionCount: 15,
      difficulty: BattleDifficulty.medium,
      isTimed: true,
      timeLimit: 600, // 10 minutes
      showHints: true,
      showExplanations: true,
    ).then((error) {
      if (!mounted) return;
      if (error == null && provider.currentPracticeSession != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PracticeSessionScreen(
              session: provider.currentPracticeSession!,
            ),
          ),
        );
      } else if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    });
  }

  void _showMaterialInfo(StudyMaterial material) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(material.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Subject: ${material.subject}'),
            Text('Questions: ${material.stats.totalQuestions}'),
            Text(
                'Coverage: ${material.stats.usagePercentage.toStringAsFixed(0)}%'),
            if (material.description != null)
              Text('Description: ${material.description}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _viewSessionResults(PracticeSession session) {
    // Navigate to results screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Viewing session results...')),
    );
  }

  void _continueSession(
      EnhancedBattleProvider provider, PracticeSession session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PracticeSessionScreen(session: session),
      ),
    );
  }
}
