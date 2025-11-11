import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../navigation/app_router.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../services/spaced_repetition_service.dart';
import '../../services/ai/claude_service.dart';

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

  late TabController _tabController;
  bool _isLoading = true;

  // Data
  List<Map<String, dynamic>> _weakSpots = [];
  List<Map<String, dynamic>> _failedExamSections = [];
  List<Map<String, dynamic>> _dueForReview = [];
  Map<String, double> _masteryLevels = {};
  List<Map<String, dynamic>> _reviewNotes = [];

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
        _loadReviewNotes(user.uid),
      ]);
    } catch (e) {
      debugPrint('Error loading review data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadWeakSpots(String userId) async {
    final weakSpots = await _spacedRepetitionService.getWeakSpots(userId);
    setState(() => _weakSpots = weakSpots);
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

  Future<void> _loadReviewNotes(String userId) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('review_notes')
        .orderBy('createdAt', descending: true)
        .limit(10)
        .get();

    setState(() {
      _reviewNotes =
          snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    });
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
                Tab(text: 'Notes'),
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
                      _buildReviewNotesTab(),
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
    if (_weakSpots.isEmpty) {
      return _buildEmptyState(
        icon: Icons.celebration,
        title: 'No Weak Spots!',
        message: 'You\'re doing great! All topics are progressing well.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _weakSpots.length,
      itemBuilder: (context, index) {
        final weakSpot = _weakSpots[index];
        final subject = weakSpot['subject'] ?? 'Unknown';
        final topic = weakSpot['topic'] ?? 'Unknown';
        final quality = weakSpot['lastQuality'] ?? 0;
        final nextReview = weakSpot['nextReview'] as Timestamp?;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: _getQualityColor(quality),
                child: Text(
                  quality.toString(),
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
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    subject,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (nextReview != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Next review: ${_formatDate(nextReview.toDate())}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
              trailing: ElevatedButton(
                onPressed: () => _startPracticeSession(weakSpot),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white24,
                ),
                child: const Text('Practice'),
              ),
            ),
          ),
        );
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
                      ElevatedButton(
                        onPressed: () => _generatePracticeQuestions(section),
                        child: const Text('Generate Practice Questions'),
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

  Widget _buildReviewNotesTab() {
    if (_reviewNotes.isEmpty) {
      return _buildEmptyState(
        icon: Icons.note_add,
        title: 'No Review Notes',
        message: 'Weekly review notes will appear here.',
        action: ElevatedButton.icon(
          onPressed: _createReviewNote,
          icon: const Icon(Icons.add),
          label: const Text('Create Note'),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _reviewNotes.length,
      itemBuilder: (context, index) {
        final note = _reviewNotes[index];
        final content = note['content'] ?? '';
        final createdAt = note['createdAt'] as Timestamp?;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (createdAt != null) ...[
                    Text(
                      _formatDate(createdAt.toDate()),
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    content,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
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

  Color _getQualityColor(int quality) {
    if (quality >= 4) return Colors.green;
    if (quality >= 3) return Colors.orange;
    return Colors.red;
  }

  Color _getMasteryColor(double mastery) {
    if (mastery >= 0.9) return Colors.green;
    if (mastery >= 0.7) return Colors.blue;
    if (mastery >= 0.5) return Colors.orange;
    return Colors.red;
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

  Future<void> _startPracticeSession(Map<String, dynamic> weakSpot) async {
    // Generate practice questions for weak spot
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final questions = await _generatePracticeQuestionsForWeakSpot(weakSpot);

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (questions.isEmpty) {
        _showError('Failed to generate practice questions');
        return;
      }

      // Navigate to practice session screen (would need to create this)
      _showSuccess('Generated ${questions.length} practice questions!');
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _showError('Error: $e');
      }
    }
  }

  Future<List<Map<String, dynamic>>> _generatePracticeQuestionsForWeakSpot(
      Map<String, dynamic> weakSpot) async {
    final subject = weakSpot['subject'];
    final topic = weakSpot['topic'];

    final prompt = '''Generate 5 practice questions for this weak spot:

Subject: $subject
Topic: $topic

Create questions with varying difficulty (2 easy, 2 medium, 1 hard).
Include multiple choice, fill-in-blank, and short answer types.

Return JSON array:
[
  {
    "type": "multiple_choice",
    "difficulty": "easy",
    "question": "...",
    "options": ["A", "B", "C", "D"],
    "correctAnswer": "A",
    "explanation": "..."
  }
]''';

    final response = await _claudeService.chat(prompt);

    // Parse JSON response
    try {
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;
      if (jsonStart != -1 && jsonEnd > jsonStart) {
        // Would need to parse this properly with json.decode
        // For now, return empty list
        return [];
      }
    } catch (e) {
      debugPrint('Error parsing questions: $e');
    }

    return [];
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

  Future<void> _createReviewNote() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Review Note'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Enter your review notes...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('review_notes')
            .add({
          'content': result,
          'createdAt': FieldValue.serverTimestamp(),
        });

        _loadReviewNotes(user.uid);
        _showSuccess('Review note saved!');
      }
    }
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
