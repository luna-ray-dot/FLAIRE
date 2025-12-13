import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../navigation/app_router.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../services/spaced_repetition_service.dart';
import '../../services/ai/claude_service.dart';
import '../../services/analytics/ai_analytics_service.dart';
import '../../services/weak_spot_enhancement_service.dart';
import '../../models/analytics/weak_spot_analysis.dart';
import '../../models/note_snippet.dart';
import '../../models/weak_spot_progress.dart';
import '../../widgets/review/progress_timeline_widget.dart';
import '../../widgets/review/related_notes_widget.dart';
import '../review/failed_questions_flashcard_screen.dart';
import '../../services/journal_service.dart';

/// Phase 6: Review/Retention System
/// Comprehensive review screen with:
/// - Weekly review notes
/// - Exam failed sections
/// - Weak spots from study sessions
/// - Mastery level tracking
/// - Spaced repetition due items
class RetentionReviewScreen extends StatefulWidget {
  const RetentionReviewScreen({super.key});

  @override
  State<RetentionReviewScreen> createState() => _RetentionReviewScreenState();
}

class _RetentionReviewScreenState extends State<RetentionReviewScreen>
    with SingleTickerProviderStateMixin {
  final _spacedRepetitionService = SpacedRepetitionService();
  final _claudeService = ClaudeService();
  final _firestore = FirebaseFirestore.instance;
  final _aiAnalyticsService = AIAnalyticsService();
  final _enhancementService = WeakSpotEnhancementService();

  late TabController _tabController;
  bool _isLoading = true;

  // Data
  List<WeakSpotAnalysis> _weakSpots = [];
  Map<String, dynamic> _studyPatterns = {};
  Map<String, dynamic> _performanceTrends = {};
  List<Map<String, dynamic>> _insights = [];
  List<Map<String, dynamic>> _failedExamSections = [];
  List<Map<String, dynamic>> _dueForReview = [];
  Map<String, double> _masteryLevels = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadReviewData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadReviewData() async {
    setState(() => _isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // Load all review data in parallel
      await Future.wait([
        _loadWeakSpots(user.uid),
        _loadFailedExamSections(user.uid),
        _loadDueForReview(user.uid),
        _loadMasteryLevels(user.uid),
      ]);
    } catch (e) {
      debugPrint('Error loading review data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadWeakSpots(String userId) async {
    try {
      // Load comprehensive AI analytics data
      final analyticsData = await _aiAnalyticsService.getDashboardAnalytics();

      setState(() {
        _weakSpots =
            List<WeakSpotAnalysis>.from(analyticsData['weakSpots'] ?? []);
        _studyPatterns = analyticsData['studyPatterns'] ?? {};
        _performanceTrends = analyticsData['performanceTrends'] ?? {};
        _insights = List<Map<String, dynamic>>.from(
            analyticsData['predictiveInsights'] ?? []);
      });
    } catch (e) {
      debugPrint('Error loading AI analytics: $e');
      setState(() {
        _weakSpots = [];
        _studyPatterns = {};
        _performanceTrends = {};
        _insights = [];
      });
    }
  }

  Future<void> _loadFailedExamSections(String userId) async {
    final snapshot = await _firestore
        .collection('exam_submissions')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'released')
        .orderBy('submittedAt', descending: true)
        .limit(10)
        .get();

    final List<Map<String, dynamic>> failedSections = [];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final failed = data['failedSections'] as List<dynamic>? ?? [];

      for (final section in failed) {
        failedSections.add({
          'examId': data['examId'],
          'submittedAt': data['submittedAt'],
          'subject': section['subject'],
          'topic': section['topic'],
          'question': section['question'],
          'feedback': section['feedback'],
        });
      }
    }

    setState(() => _failedExamSections = failedSections);
  }

  Future<void> _loadDueForReview(String userId) async {
    final due = await _spacedRepetitionService.getLessonsDueToday(userId);
    setState(() => _dueForReview = due);
  }

  Future<void> _loadMasteryLevels(String userId) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('spaced_repetition')
        .get();

    final Map<String, double> masteryMap = {};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final mastery = _spacedRepetitionService.calculateMastery(
        repetitions: data['repetitions'] ?? 0,
        easeFactor: data['easeFactor'] ?? 2.5,
        quality: data['lastQuality'] ?? 0,
      );

      final topic = '${data['subject']} - ${data['topic']}';
      masteryMap[topic] = mastery;
    }

    setState(() => _masteryLevels = masteryMap);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GradientScaffold(
          appBar: AppBar(
            title: const Text(
              'Review & Retention',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: _loadReviewData,
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              tabs: const [
                Tab(text: 'Weak Spots'),
                Tab(text: 'Failed Exams'),
                Tab(text: 'Due Today'),
                Tab(text: 'Mastery'),
                Tab(text: 'Diary'),
              ],
            ),
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.only(bottom: 100),
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildWeakSpotsTab(),
                      _buildFailedExamSectionsTab(),
                      _buildDueForReviewTab(),
                      _buildMasteryLevelsTab(),
                      _buildDiaryTab(),
                    ],
                  ),
                ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.reviewRoute,
          ),
        ),
      ],
    );
  }

  Widget _buildWeakSpotsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Performance Overview Section
        if (_performanceTrends.isNotEmpty) _buildPerformanceOverview(),

        const SizedBox(height: 16),

        // Study Patterns Section
        if (_studyPatterns.isNotEmpty) _buildStudyPatternsCard(),

        const SizedBox(height: 16),

        // Insights Section
        if (_insights.isNotEmpty) ...[
          Text(
            '💡 AI Insights',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ..._insights.map((insight) => _buildInsightCard(insight)),
          const SizedBox(height: 16),
        ],

        // Weak Spots Section
        Text(
          '🎯 Weak Spots',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),

        if (_weakSpots.isEmpty)
          _buildEmptyState(
            icon: Icons.celebration,
            title: 'No Weak Spots!',
            message: 'You\'re doing great! All topics are progressing well.',
          )
        else
          ..._weakSpots.map((weakSpot) => _buildWeakSpotCard(weakSpot)),
      ],
    );
  }

  Widget _buildPerformanceOverview() {
    final avgScore = _performanceTrends['averageScore'] as double? ?? 0.0;
    final highScore = _performanceTrends['highestScore'] as double? ?? 0.0;
    final lowScore = _performanceTrends['lowestScore'] as double? ?? 0.0;
    final trend = _performanceTrends['trend'] as String? ?? 'stable';
    final trendPercent =
        _performanceTrends['trendPercentage'] as double? ?? 0.0;

    Color trendColor = Colors.grey;
    IconData trendIcon = Icons.trending_flat;
    if (trend == 'improving') {
      trendColor = Colors.green;
      trendIcon = Icons.trending_up;
    } else if (trend == 'declining') {
      trendColor = Colors.red;
      trendIcon = Icons.trending_down;
    }

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📊 Performance Overview',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatColumn(
                    '${avgScore.toStringAsFixed(1)}%', 'Average', Colors.blue),
                _buildStatColumn('${highScore.toStringAsFixed(1)}%', 'Highest',
                    Colors.green),
                _buildStatColumn(
                    '${lowScore.toStringAsFixed(1)}%', 'Lowest', Colors.orange),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: trendColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(trendIcon, color: trendColor),
                  const SizedBox(width: 8),
                  Text(
                    'Trend: ${trend.toUpperCase()} (${trendPercent.toStringAsFixed(1)}%)',
                    style: TextStyle(
                      color: trendColor,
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
  }

  Widget _buildStatColumn(String value, String label, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildStudyPatternsCard() {
    final totalHours = _studyPatterns['totalHours'] as int? ?? 0;
    final activeDays = _studyPatterns['activeDays'] as int? ?? 0;
    final avgDaily = _studyPatterns['avgDailyMinutes'] as int? ?? 0;
    final peakHour =
        _studyPatterns['peakStudyHourFormatted'] as String? ?? 'N/A';
    final mostStudied =
        _studyPatterns['mostStudiedSubject'] as String? ?? 'None';

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📚 Study Patterns (Last 30 Days)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildPatternRow(
                Icons.schedule, 'Total Study Time', '$totalHours hours'),
            const SizedBox(height: 12),
            _buildPatternRow(
                Icons.calendar_today, 'Active Days', '$activeDays days'),
            const SizedBox(height: 12),
            _buildPatternRow(
                Icons.access_time, 'Daily Average', '$avgDaily minutes'),
            const SizedBox(height: 12),
            _buildPatternRow(Icons.wb_sunny, 'Peak Study Time', peakHour),
            const SizedBox(height: 12),
            _buildPatternRow(Icons.book, 'Most Studied', mostStudied),
          ],
        ),
      ),
    );
  }

  Widget _buildPatternRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.white70),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildInsightCard(Map<String, dynamic> insight) {
    final type = insight['type'] as String;
    final title = insight['title'] as String;
    final description = insight['description'] as String;
    final icon = insight['icon'] as String;

    Color bgColor;
    Color textColor;
    switch (type) {
      case 'positive':
        bgColor = Colors.green.withValues(alpha: 0.2);
        textColor = Colors.green;
        break;
      case 'warning':
        bgColor = Colors.orange.withValues(alpha: 0.2);
        textColor = Colors.orange;
        break;
      default:
        bgColor = Colors.blue.withValues(alpha: 0.2);
        textColor = Colors.blue;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeakSpotCard(WeakSpotAnalysis weakSpot) {
    final color = _getMasteryColor(weakSpot.masteryLevel);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.all(16),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            leading: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      weakSpot.subject,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getUrgencyColor(weakSpot.urgency)
                            .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        weakSpot.urgency.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _getUrgencyColor(weakSpot.urgency),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  weakSpot.topic,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mastery Level',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: weakSpot.masteryLevel,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.2),
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${(weakSpot.masteryLevel * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${weakSpot.correctAttempts}/${weakSpot.totalAttempts}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Correct',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (weakSpot.daysSinceLastReview > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Last reviewed ${weakSpot.daysSinceLastReview} days ago',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _startWeakSpotPractice(weakSpot),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Practice Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            children: [
              // Progress Timeline Section
              FutureBuilder<List<WeakSpotProgress>>(
                future: _enhancementService.getProgressTimeline(
                  userId: FirebaseAuth.instance.currentUser?.uid ?? '',
                  subject: weakSpot.subject,
                  topic: weakSpot.topic,
                ),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    children: [
                      const Divider(color: Colors.white24, height: 24),
                      ProgressTimelineWidget(
                        progressData: snapshot.data!,
                        subject: weakSpot.subject,
                        topic: weakSpot.topic,
                      ),
                    ],
                  );
                },
              ),

              // Related Notes Section
              FutureBuilder<List<NoteSnippet>>(
                future: _enhancementService.getRelatedNotes(
                  userId: FirebaseAuth.instance.currentUser?.uid ?? '',
                  subject: weakSpot.subject,
                  topic: weakSpot.topic,
                ),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    children: [
                      const Divider(color: Colors.white24, height: 24),
                      RelatedNotesWidget(
                        notes: snapshot.data!,
                        subject: weakSpot.subject,
                        topic: weakSpot.topic,
                        onNoteClick: (note) {
                          showDialog(
                            context: context,
                            builder: (context) => NoteDetailDialog(note: note),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getMasteryColor(double mastery) {
    if (mastery >= 0.8) return Colors.green;
    if (mastery >= 0.6) return Colors.yellow[700]!;
    if (mastery >= 0.4) return Colors.orange;
    return Colors.red;
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.yellow[700]!;
      default:
        return Colors.green;
    }
  }

  void _startWeakSpotPractice(WeakSpotAnalysis weakSpot) {
    // Navigate to specialized weak spot practice session
    Navigator.pushNamed(
      context,
      AppRouter.weakSpotPracticeRoute,
      arguments: {
        'subject': weakSpot.subject,
        'topic': weakSpot.topic,
        'initialMastery': weakSpot.masteryLevel,
      },
    );
  }

  Widget _buildFailedExamSectionsTab() {
    if (_failedExamSections.isEmpty) {
      return _buildEmptyState(
        icon: Icons.check_circle,
        title: 'No Failed Sections',
        message: 'You haven\'t failed any exam sections recently!',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _failedExamSections.length,
      itemBuilder: (context, index) {
        final section = _failedExamSections[index];
        final topic = section['topic'] ?? 'Unknown';
        final subject = section['subject'] ?? 'Unknown';
        final question = section['question'] ?? '';
        final feedback = section['feedback'] ?? '';
        final submittedAt = section['submittedAt'] as Timestamp?;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            child: ExpansionTile(
              leading: const Icon(Icons.error_outline, color: Colors.redAccent),
              title: Text(
                topic,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    subject,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (submittedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Failed on: ${_formatDate(submittedAt.toDate())}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Question:',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        question,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Feedback:',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        feedback,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        FailedQuestionsFlashcardScreen(
                                      subject: subject,
                                      topic: topic,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.style),
                              label: const Text('View Flashcards'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _generatePracticeQuestions(section),
                              icon: const Icon(Icons.psychology),
                              label: const Text('AI Practice'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDueForReviewTab() {
    if (_dueForReview.isEmpty) {
      return _buildEmptyState(
        icon: Icons.calendar_today,
        title: 'Nothing Due Today',
        message: 'You\'re all caught up! Check back tomorrow.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _dueForReview.length,
      itemBuilder: (context, index) {
        final lesson = _dueForReview[index];
        final subject = lesson['subject'] ?? 'Unknown';
        final topic = lesson['topic'] ?? 'Unknown';
        final repetitions = lesson['repetitions'] ?? 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.blueAccent,
                child: Text(
                  '$repetitions',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                topic,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                subject,
                style: const TextStyle(color: Colors.white70),
              ),
              trailing: ElevatedButton(
                onPressed: () => _reviewLesson(lesson),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white24,
                ),
                child: const Text('Review'),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMasteryLevelsTab() {
    if (_masteryLevels.isEmpty) {
      return _buildEmptyState(
        icon: Icons.school,
        title: 'No Mastery Data',
        message: 'Start studying to track your mastery levels!',
      );
    }

    // Sort by mastery level
    final sortedEntries = _masteryLevels.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedEntries.length,
      itemBuilder: (context, index) {
        final entry = sortedEntries[index];
        final topic = entry.key;
        final mastery = entry.value;
        final percentage = (mastery * 100).toInt();
        final color = _getMasteryColor(mastery);

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          topic,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$percentage%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: mastery,
                      backgroundColor: Colors.white24,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      minHeight: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getMasteryLabel(mastery),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDiaryTab() {
    final journalService = JournalService();

    return FutureBuilder<void>(
      future: journalService.initialize(),
      builder: (context, snapshot) {
        final entries = journalService.entries.take(10).toList();

        return Column(
          children: [
            // Header with navigation to full diary
            Padding(
              padding: const EdgeInsets.all(16),
              child: GlassCard(
                child: InkWell(
                  onTap: () =>
                      Navigator.pushNamed(context, AppRouter.journalListRoute),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.purple.shade400,
                                Colors.blue.shade400
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.book,
                              color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Study Diary',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Record your learning journey, reflections, and insights',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios,
                            color: Colors.white54, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Recent entries preview
            Expanded(
              child: entries.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.book_outlined,
                      title: 'Start Your Study Diary',
                      message:
                          'Document your learning journey, track progress, and reflect on your studies.',
                      action: ElevatedButton.icon(
                        onPressed: () => Navigator.pushNamed(
                            context, AppRouter.journalEditorRoute),
                        icon: const Icon(Icons.edit),
                        label: const Text('Write First Entry'),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GlassCard(
                            child: InkWell(
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRouter.journalEditorRoute,
                                arguments: entry.id,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (entry.mood.isNotEmpty &&
                                            entry.mood != 'neutral') ...[
                                          _getMoodEmoji(entry.mood),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: Text(
                                            entry.title,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (entry.isPinned)
                                          const Icon(Icons.push_pin,
                                              color: Colors.amber, size: 16),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      entry.content,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _formatDate(entry.updatedAt),
                                          style: const TextStyle(
                                            color: Colors.white38,
                                            fontSize: 12,
                                          ),
                                        ),
                                        if (entry.tags.isNotEmpty)
                                          Wrap(
                                            spacing: 4,
                                            children: entry.tags
                                                .take(2)
                                                .map((tag) => Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 8,
                                                          vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: 0.1),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(12),
                                                      ),
                                                      child: Text(
                                                        tag,
                                                        style: const TextStyle(
                                                          color: Colors.white54,
                                                          fontSize: 10,
                                                        ),
                                                      ),
                                                    ))
                                                .toList(),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _getMoodEmoji(String mood) {
    final moodEmojis = {
      'happy': '😊',
      'excited': '🎉',
      'focused': '🎯',
      'tired': '😴',
      'stressed': '😰',
      'confident': '💪',
      'confused': '🤔',
      'motivated': '🔥',
    };
    return Text(moodEmojis[mood.toLowerCase()] ?? '📝',
        style: const TextStyle(fontSize: 18));
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.white38),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 24),
              action,
            ],
          ],
        ),
      ),
    );
  }

  String _getMasteryLabel(double mastery) {
    if (mastery >= 0.9) return 'Mastered';
    if (mastery >= 0.7) return 'Advanced';
    if (mastery >= 0.5) return 'Intermediate';
    if (mastery >= 0.3) return 'Beginner';
    return 'Needs Practice';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) return 'Today';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays < 7) return '${difference.inDays} days ago';

    return '${date.month}/${date.day}/${date.year}';
  }

  Future<void> _generatePracticeQuestions(Map<String, dynamic> section) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final topic = section['topic'];
      final subject = section['subject'];

      final prompt = '''Generate 3 similar practice questions for:

Subject: $subject
Topic: $topic
Original Question: ${section['question']}

Return JSON array of questions with answers and explanations.''';

      await _claudeService.chat(prompt);

      if (!mounted) return;
      Navigator.pop(context);

      _showSuccess('Practice questions generated!');
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showError('Error: $e');
      }
    }
  }

  Future<void> _reviewLesson(Map<String, dynamic> lesson) async {
    _showSuccess('Starting review session for ${lesson['topic']}...');
    // Would navigate to study session screen
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
