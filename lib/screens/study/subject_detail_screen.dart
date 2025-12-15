import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/subject.dart';
import '../../providers/study_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/animations/animated_card.dart';
import 'flashcard_player_screen.dart';
import '../documents/document_upload_screen.dart';

/// Subject Detail Screen with comprehensive progress tracking
class SubjectDetailScreen extends StatefulWidget {
  final Subject subject;

  const SubjectDetailScreen({
    super.key,
    required this.subject,
  });

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  bool _isLoading = true;
  int _cardsDue = 0;
  int _cardsReviewed = 0;
  int _studyStreak = 0;
  int _longestStreak = 0;
  List<Map<String, dynamic>> _recentActivity = [];
  Map<String, dynamic> _performanceData = {};

  @override
  void initState() {
    super.initState();
    _loadSubjectDetails();
  }

  Future<void> _loadSubjectDetails() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);

      if (authProvider.user != null) {
        // Load subject-specific data
        await Future.wait([
          _loadCardsDue(studyProvider, authProvider.user!.id),
          _loadStudyStreak(authProvider.user!.id),
          _loadRecentActivity(authProvider.user!.id),
          _loadPerformanceData(authProvider.user!.id),
        ]);
      }
    } catch (e) {
      debugPrint('Error loading subject details: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadCardsDue(StudyProvider studyProvider, String userId) async {
    try {
      final now = DateTime.now();

      // Query flashcards for this subject
      final flashcardsSnapshot = await FirebaseFirestore.instance
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: widget.subject.id)
          .get();

      int dueCount = 0;
      int reviewedCount = 0;

      for (var doc in flashcardsSnapshot.docs) {
        final data = doc.data();
        final nextReviewDate = data['nextReviewDate'] as Timestamp?;
        final reviewCount = data['reviewCount'] as int? ?? 0;

        // Count cards due for review (nextReviewDate is null or in the past)
        if (nextReviewDate == null || nextReviewDate.toDate().isBefore(now)) {
          dueCount++;
        }

        // Count cards that have been reviewed at least once
        if (reviewCount > 0) {
          reviewedCount++;
        }
      }

      setState(() {
        _cardsDue = dueCount;
        _cardsReviewed = reviewedCount;
      });
    } catch (e) {
      debugPrint('Error loading cards due: $e');
      // Set to 0 on error instead of showing wrong data
      setState(() {
        _cardsDue = 0;
        _cardsReviewed = 0;
      });
    }
  }

  Future<void> _loadStudyStreak(String userId) async {
    try {
      // Query study sessions for this subject, ordered by date descending
      final sessionsSnapshot = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: widget.subject.id)
          .orderBy('date', descending: true)
          .get();

      if (sessionsSnapshot.docs.isEmpty) {
        setState(() {
          _studyStreak = 0;
          _longestStreak = 0;
        });
        return;
      }

      // Calculate streaks
      int currentStreak = 0;
      int longestStreak = 0;
      int tempStreak = 0;
      DateTime? lastDate;
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);

      // Track unique study dates
      Set<String> studyDates = {};
      for (var doc in sessionsSnapshot.docs) {
        final timestamp = doc.data()['date'] as Timestamp?;
        if (timestamp != null) {
          final date = timestamp.toDate();
          final dateKey = '${date.year}-${date.month}-${date.day}';
          studyDates.add(dateKey);
        }
      }

      // Convert to sorted list of dates
      List<DateTime> sortedDates = studyDates.map((dateStr) {
        final parts = dateStr.split('-');
        return DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }).toList()
        ..sort((a, b) => b.compareTo(a)); // Descending order

      // Calculate current streak (must include today or yesterday)
      if (sortedDates.isNotEmpty) {
        final mostRecentDate = sortedDates[0];
        final daysDiff = todayDate.difference(mostRecentDate).inDays;

        if (daysDiff <= 1) {
          // Streak is active (studied today or yesterday)
          currentStreak = 1;
          lastDate = sortedDates[0];

          for (int i = 1; i < sortedDates.length; i++) {
            final currentDate = sortedDates[i];
            final diff = lastDate!.difference(currentDate).inDays;

            if (diff == 1) {
              // Consecutive day
              currentStreak++;
              lastDate = currentDate;
            } else {
              // Streak broken
              break;
            }
          }
        }
      }

      // Calculate longest streak from all historical data
      if (sortedDates.isNotEmpty) {
        tempStreak = 1;
        longestStreak = 1;
        lastDate = sortedDates[0];

        for (int i = 1; i < sortedDates.length; i++) {
          final currentDate = sortedDates[i];
          final diff = lastDate!.difference(currentDate).inDays;

          if (diff == 1) {
            // Consecutive day
            tempStreak++;
            longestStreak =
                tempStreak > longestStreak ? tempStreak : longestStreak;
          } else {
            // Streak broken, reset temp streak
            tempStreak = 1;
          }
          lastDate = currentDate;
        }
      }

      setState(() {
        _studyStreak = currentStreak;
        _longestStreak = longestStreak;
      });
    } catch (e) {
      debugPrint('Error loading study streak: $e');
      setState(() {
        _studyStreak = 0;
        _longestStreak = 0;
      });
    }
  }

  Future<void> _loadRecentActivity(String userId) async {
    try {
      List<Map<String, dynamic>> activities = [];

      // 1. Fetch flashcard review sessions
      final reviewsSnapshot = await FirebaseFirestore.instance
          .collection('flashcard_reviews')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: widget.subject.id)
          .orderBy('timestamp', descending: true)
          .limit(10)
          .get();

      for (var doc in reviewsSnapshot.docs) {
        final data = doc.data();
        final cardsReviewed = data['cardsReviewed'] as int? ?? 0;
        activities.add({
          'type': 'review',
          'title':
              'Reviewed $cardsReviewed flashcard${cardsReviewed != 1 ? 's' : ''}',
          'timestamp': (data['timestamp'] as Timestamp).toDate(),
          'icon': Icons.school,
        });
      }

      // 2. Fetch document uploads
      final docsSnapshot = await FirebaseFirestore.instance
          .collection('documents')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: widget.subject.id)
          .orderBy('createdAt', descending: true)
          .limit(10)
          .get();

      for (var doc in docsSnapshot.docs) {
        final data = doc.data();
        final fileName = data['name'] as String? ?? 'document';
        activities.add({
          'type': 'upload',
          'title': 'Uploaded $fileName',
          'timestamp': (data['createdAt'] as Timestamp).toDate(),
          'icon': Icons.upload_file,
        });
      }

      // 3. Fetch study sessions
      final sessionsSnapshot = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: widget.subject.id)
          .orderBy('date', descending: true)
          .limit(10)
          .get();

      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final duration = data['duration'] as int? ?? 0;
        final minutes = (duration / 60).round();
        activities.add({
          'type': 'study',
          'title': 'Study session ($minutes min)',
          'timestamp': (data['date'] as Timestamp).toDate(),
          'icon': Icons.check_circle,
        });
      }

      // 4. Fetch quiz results (if they exist)
      try {
        final quizSnapshot = await FirebaseFirestore.instance
            .collection('quiz_results')
            .where('userId', isEqualTo: userId)
            .where('subjectId', isEqualTo: widget.subject.id)
            .orderBy('completedAt', descending: true)
            .limit(5)
            .get();

        for (var doc in quizSnapshot.docs) {
          final data = doc.data();
          final score = data['score'] as num? ?? 0;
          final scorePercent = (score * 100).round();
          activities.add({
            'type': 'quiz',
            'title': 'Quiz completed: $scorePercent%',
            'timestamp': (data['completedAt'] as Timestamp).toDate(),
            'icon': Icons.quiz,
          });
        }
      } catch (e) {
        // Quiz collection might not exist yet, that's okay
        debugPrint('Quiz results not available: $e');
      }

      // Sort all activities by timestamp (most recent first)
      activities.sort((a, b) =>
          (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime));

      // Limit to 20 most recent activities
      final recentActivities = activities.take(20).toList();

      setState(() {
        _recentActivity = recentActivities;
      });
    } catch (e) {
      debugPrint('Error loading recent activity: $e');
      setState(() {
        _recentActivity = [];
      });
    }
  }

  Future<void> _loadPerformanceData(String userId) async {
    try {
      final now = DateTime.now();
      final sevenDaysAgo =
          now.subtract(const Duration(days: 6)); // Include today = 7 days

      // Initialize arrays for 7 days (today is index 6)
      List<double> weeklyProgress = List.filled(7, 0.0);
      List<double> accuracyTrend = List.filled(7, 0.0);
      List<int> accuracyCount = List.filled(7, 0); // Track count for averaging

      // 1. Fetch study sessions for last 7 days
      final sessionsSnapshot = await FirebaseFirestore.instance
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: widget.subject.id)
          .where('date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
          .orderBy('date', descending: false)
          .get();

      // Map sessions by day and calculate average mastery per day
      Map<int, List<double>> masteryByDay = {};
      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final timestamp = data['date'] as Timestamp;
        final sessionDate = timestamp.toDate();
        final daysDiff = now.difference(sessionDate).inDays;

        if (daysDiff >= 0 && daysDiff < 7) {
          final dayIndex =
              6 - daysDiff; // Reverse index (oldest = 0, today = 6)

          // Get mastery level from session (if available)
          final mastery =
              data['masteryLevel'] as double? ?? widget.subject.masteryLevel;

          if (!masteryByDay.containsKey(dayIndex)) {
            masteryByDay[dayIndex] = [];
          }
          masteryByDay[dayIndex]!.add(mastery);
        }
      }

      // Calculate average mastery per day
      masteryByDay.forEach((dayIndex, masteryLevels) {
        if (masteryLevels.isNotEmpty) {
          weeklyProgress[dayIndex] =
              masteryLevels.reduce((a, b) => a + b) / masteryLevels.length;
        }
      });

      // Fill empty days with interpolated values or carry forward last known value
      double lastKnownMastery = widget.subject.masteryLevel;
      for (int i = 0; i < 7; i++) {
        if (weeklyProgress[i] == 0.0 && i > 0) {
          weeklyProgress[i] = weeklyProgress[i - 1] == 0.0
              ? lastKnownMastery
              : weeklyProgress[i - 1];
        } else if (weeklyProgress[i] > 0.0) {
          lastKnownMastery = weeklyProgress[i];
        }
      }

      // If still all zeros, use current mastery level
      if (weeklyProgress.every((v) => v == 0.0)) {
        weeklyProgress = List.filled(7, widget.subject.masteryLevel);
      }

      // 2. Fetch flashcard reviews for accuracy calculation
      final reviewsSnapshot = await FirebaseFirestore.instance
          .collection('flashcard_reviews')
          .where('userId', isEqualTo: userId)
          .where('subjectId', isEqualTo: widget.subject.id)
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
          .orderBy('timestamp', descending: false)
          .get();

      // Calculate accuracy per day from review ratings
      Map<int, Map<String, int>> reviewsByDay = {};
      for (var doc in reviewsSnapshot.docs) {
        final data = doc.data();
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        final daysDiff = now.difference(timestamp).inDays;

        if (daysDiff >= 0 && daysDiff < 7) {
          final dayIndex = 6 - daysDiff;

          if (!reviewsByDay.containsKey(dayIndex)) {
            reviewsByDay[dayIndex] = {'correct': 0, 'total': 0};
          }

          // Assume 'Good' and 'Easy' ratings are correct, 'Again' and 'Hard' are incorrect
          final rating = data['rating'] as String? ?? 'Good';
          reviewsByDay[dayIndex]!['total'] =
              reviewsByDay[dayIndex]!['total']! + 1;

          if (rating == 'Good' || rating == 'Easy') {
            reviewsByDay[dayIndex]!['correct'] =
                reviewsByDay[dayIndex]!['correct']! + 1;
          }
        }
      }

      // Calculate accuracy percentage per day
      reviewsByDay.forEach((dayIndex, counts) {
        final total = counts['total']!;
        final correct = counts['correct']!;
        if (total > 0) {
          accuracyTrend[dayIndex] = (correct / total) * 100;
          accuracyCount[dayIndex] = total;
        }
      });

      // Fill empty accuracy days with reasonable defaults
      double lastKnownAccuracy = 75.0; // Default starting accuracy
      for (int i = 0; i < 7; i++) {
        if (accuracyTrend[i] == 0.0 && accuracyCount[i] == 0) {
          // No data for this day
          if (i > 0 && accuracyTrend[i - 1] > 0.0) {
            accuracyTrend[i] = accuracyTrend[i - 1]; // Carry forward
          } else {
            accuracyTrend[i] = lastKnownAccuracy;
          }
        } else if (accuracyTrend[i] > 0.0) {
          lastKnownAccuracy = accuracyTrend[i];
        }
      }

      setState(() {
        _performanceData = {
          'weeklyProgress': weeklyProgress,
          'accuracyTrend': accuracyTrend,
        };
      });
    } catch (e) {
      debugPrint('Error loading performance data: $e');
      // Provide fallback data: use current mastery level
      setState(() {
        _performanceData = {
          'weeklyProgress': List.filled(7, widget.subject.masteryLevel),
          'accuracyTrend': List.filled(7, 75.0),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectColor = Color(
      int.parse(widget.subject.color.replaceFirst('#', '0xFF')),
    );

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          widget.subject.name,
          style: ResponsiveTypography.headline2(context),
        ),
        backgroundColor: subjectColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: () {
              // Open edit subject dialog
              _showEditSubjectDialog();
            },
          ),
          // Mastered content management menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) {
              switch (value) {
                case 'archive':
                  _showArchiveConfirmation();
                  break;
                case 'delete':
                  _showDeleteConfirmation();
                  break;
              }
            },
            itemBuilder: (context) => [
              // Only show archive/delete if subject has high mastery
              if (widget.subject.masteryLevel >= 85) ...[
                const PopupMenuItem(
                  value: 'archive',
                  child: Row(
                    children: [
                      Icon(Icons.archive_outlined, color: Colors.orange),
                      SizedBox(width: 8),
                      Text('Archive (Mastered)'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete Subject'),
                    ],
                  ),
                ),
              ] else ...[
                PopupMenuItem(
                  enabled: false,
                  child: Text(
                    'Master this subject (${widget.subject.masteryLevel.toInt()}%/85%) to archive or delete',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadSubjectDetails,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Subject Progress Card
                    _buildProgressCard(),
                    const SizedBox(height: 16),

                    // Cards Due Card
                    _buildCardsDueCard(subjectColor),
                    const SizedBox(height: 16),

                    // Study Streak Card
                    _buildStudyStreakCard(subjectColor),
                    const SizedBox(height: 16),

                    // Performance Charts
                    _buildPerformanceChartsSection(),
                    const SizedBox(height: 16),

                    // Recent Activity
                    _buildRecentActivitySection(),
                    const SizedBox(height: 16),

                    // Quick Actions
                    _buildQuickActionsSection(subjectColor),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProgressCard() {
    final masteryPercentage = widget.subject.masteryLevel;
    final cardsMastered =
        (widget.subject.totalCards * (masteryPercentage / 100)).round();

    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTheme.gradientText(
              'Mastery Progress',
              style: ResponsiveTypography.headline3(context).copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                // Circular Progress
                SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: CircularProgressIndicator(
                          value: masteryPercentage / 100,
                          strokeWidth: 12,
                          backgroundColor: Colors.white.withValues(alpha: 0.3),
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${masteryPercentage.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            'Mastered',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().scale(delay: 200.ms, duration: 400.ms),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatRow(
                        'Cards Mastered',
                        '$cardsMastered / ${widget.subject.totalCards}',
                        Icons.check_circle,
                      ),
                      const SizedBox(height: 12),
                      _buildStatRow(
                        'Documents',
                        '${widget.subject.documentCount}',
                        Icons.description,
                      ),
                      const SizedBox(height: 12),
                      _buildStatRow(
                        'Total Cards',
                        '${widget.subject.totalCards}',
                        Icons.style,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: masteryPercentage / 100,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.white70),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCardsDueCard(Color subjectColor) {
    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: subjectColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.assignment,
                    color: subjectColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTheme.gradientText(
                        'Cards Due Today',
                        style: ResponsiveTypography.headline3(context).copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ready for review',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildDueStatCard(
                    'Due Now',
                    _cardsDue.toString(),
                    Colors.orange,
                    Icons.schedule,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDueStatCard(
                    'Reviewed',
                    _cardsReviewed.toString(),
                    Colors.green,
                    Icons.check_circle_outline,
                  ),
                ),
              ],
            ),
            if (_cardsDue > 0) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Navigate to flashcard player with due cards
                    final authProvider = context.read<AuthProvider>();
                    final userId = authProvider.user?.id;

                    if (userId == null) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Error: User not authenticated'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                      return;
                    }

                    final studyProvider = context.read<StudyProvider>();
                    final result = await studyProvider.getRevisionFlashcards(
                      userId: userId,
                      subjectId: widget.subject.id,
                    );

                    if (!result.isSuccess ||
                        result.data == null ||
                        result.data!.isEmpty) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(result.isSuccess
                                ? 'No cards due for review!'
                                : result.errorMessage ??
                                    'Failed to load cards'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                      return;
                    }

                    if (mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FlashcardPlayerScreen(
                            subject: widget.subject,
                            flashcards: result.data!,
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start Review Session'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: subjectColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(delay: 100.ms, duration: 400.ms)
        .slideX(begin: -0.2, end: 0);
  }

  Widget _buildDueStatCard(
      String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudyStreakCard(Color subjectColor) {
    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.orange, Colors.deepOrange],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.local_fire_department,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTheme.gradientText(
                        'Study Streak',
                        style: ResponsiveTypography.headline3(context).copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Keep it going!',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildStreakCard(
                    'Current Streak',
                    _studyStreak,
                    Icons.whatshot,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStreakCard(
                    'Longest Streak',
                    _longestStreak,
                    Icons.emoji_events,
                    Colors.amber,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(delay: 200.ms, duration: 400.ms)
        .slideX(begin: 0.2, end: 0);
  }

  Widget _buildStreakCard(String label, int days, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            '$days',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            days == 1 ? 'day' : 'days',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceChartsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Performance Trends',
          style: ResponsiveTypography.headline3(context).copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _buildMasteryTrendChart(),
        const SizedBox(height: 16),
        _buildAccuracyChart(),
      ],
    );
  }

  Widget _buildMasteryTrendChart() {
    final weeklyProgress =
        _performanceData['weeklyProgress'] as List<double>? ?? [];

    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mastery Progress (Last 7 Days)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 20,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey[200]!,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}%',
                            style: TextStyle(
                                fontSize: 10, color: Colors.grey[600]),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final days = [
                            'Mon',
                            'Tue',
                            'Wed',
                            'Thu',
                            'Fri',
                            'Sat',
                            'Sun'
                          ];
                          if (value.toInt() >= 0 &&
                              value.toInt() < days.length) {
                            return Text(
                              days[value.toInt()],
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey[600]),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: 6,
                  minY: 0,
                  maxY: 100,
                  lineBarsData: [
                    LineChartBarData(
                      spots: weeklyProgress.asMap().entries.map((entry) {
                        return FlSpot(entry.key.toDouble(), entry.value);
                      }).toList(),
                      isCurved: true,
                      gradient: AppTheme.primaryGradient,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          return FlDotCirclePainter(
                            radius: 4,
                            color: Colors.white,
                            strokeWidth: 2,
                            strokeColor: AppTheme.primaryColor,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor.withValues(alpha: 0.3),
                            AppTheme.primaryColor.withValues(alpha: 0.0),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 300.ms, duration: 400.ms);
  }

  Widget _buildAccuracyChart() {
    final accuracyTrend =
        _performanceData['accuracyTrend'] as List<double>? ?? [];

    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusL),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Review Accuracy (Last 7 Days)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}%',
                            style: TextStyle(
                                fontSize: 10, color: Colors.grey[600]),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final days = [
                            'Mon',
                            'Tue',
                            'Wed',
                            'Thu',
                            'Fri',
                            'Sat',
                            'Sun'
                          ];
                          if (value.toInt() >= 0 &&
                              value.toInt() < days.length) {
                            return Text(
                              days[value.toInt()],
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey[600]),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 20,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey[200]!,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: accuracyTrend.asMap().entries.map((entry) {
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value,
                          gradient: LinearGradient(
                            colors: [Colors.green, Colors.lightGreen],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                          width: 20,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 400.ms, duration: 400.ms);
  }

  Widget _buildRecentActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Recent Activity',
          style: ResponsiveTypography.headline3(context).copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        AnimatedCard(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppTheme.radiusL),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentActivity.length,
              separatorBuilder: (context, index) => Divider(
                height: 1,
                color: Colors.grey[200],
              ),
              itemBuilder: (context, index) {
                final activity = _recentActivity[index];
                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      activity['icon'] as IconData,
                      color: AppTheme.primaryColor,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    activity['title'] as String,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    _formatTimestamp(activity['timestamp'] as DateTime),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                );
              },
            ),
          ),
        ).animate().fadeIn(delay: 500.ms, duration: 400.ms),
      ],
    );
  }

  Widget _buildQuickActionsSection(Color subjectColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Quick Actions',
          style: ResponsiveTypography.headline3(context).copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Review Cards',
                Icons.school,
                subjectColor,
                () async {
                  // Navigate to flashcard player
                  final authProvider = context.read<AuthProvider>();
                  final userId = authProvider.user?.id;

                  if (userId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Error: User not authenticated'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final studyProvider = context.read<StudyProvider>();
                  final result = await studyProvider.getFlashcardsForSubject(
                    userId: userId,
                    subjectId: widget.subject.id,
                  );

                  if (!result.isSuccess ||
                      result.data == null ||
                      result.data!.isEmpty) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(result.isSuccess
                              ? 'No flashcards available for this subject!'
                              : result.errorMessage ?? 'Failed to load cards'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                    return;
                  }

                  if (mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FlashcardPlayerScreen(
                          subject: widget.subject,
                          flashcards: result.data!,
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Upload Document',
                Icons.upload_file,
                Colors.blue,
                () {
                  // Navigate to upload screen with subject pre-selected
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DocumentUploadScreen(
                        initialSubjectId: widget.subject.id,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return AnimatedCard(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: 600.ms, duration: 400.ms);
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, y').format(timestamp);
    }
  }

  void _showEditSubjectDialog() {
    final nameController = TextEditingController(text: widget.subject.name);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Subject'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Subject Name',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Subject name cannot be empty')),
                );
                return;
              }

              try {
                // Update subject in Firestore
                await FirebaseFirestore.instance
                    .collection('subjects')
                    .doc(widget.subject.id)
                    .update({
                  'name': newName,
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Subject updated successfully')),
                  );
                  // Reload subject details
                  _loadSubjectDetails();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error updating subject: $e')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  /// Show confirmation dialog for archiving mastered content
  void _showArchiveConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.archive_outlined, color: Colors.orange[700]),
            const SizedBox(width: 8),
            const Text('Archive Subject'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You\'ve mastered "${widget.subject.name}" with ${widget.subject.masteryLevel.toInt()}% accuracy!',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Archiving will:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            const Text('• Remove from daily study schedule'),
            const Text('• Hide from flashcard queue'),
            const Text('• Keep all your progress data'),
            const Text('• Can be restored anytime'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your progress is preserved and can be restored!',
                      style: TextStyle(fontSize: 12, color: Colors.green),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await _archiveSubject();
            },
            icon: const Icon(Icons.archive_outlined, size: 18),
            label: const Text('Archive'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  /// Show confirmation dialog for deleting mastered content
  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.delete_outline, color: Colors.red[700]),
            const SizedBox(width: 8),
            const Text('Delete Subject'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delete "${widget.subject.name}"?',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action cannot be undone! All flashcards and progress will be permanently deleted.',
                      style: TextStyle(fontSize: 12, color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Consider archiving instead if you might need this later.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showArchiveConfirmation();
            },
            child: const Text('Archive Instead'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteSubject();
            },
            icon: const Icon(Icons.delete_forever, size: 18),
            label: const Text('Delete Forever'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  /// Archive the subject
  Future<void> _archiveSubject() async {
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Archiving subject...'),
            ],
          ),
        ),
      );

      // Archive in Firestore
      await FirebaseFirestore.instance
          .collection('subjects')
          .doc(widget.subject.id)
          .update({
        'status': 'archived',
        'archivedAt': FieldValue.serverTimestamp(),
        'archivedReason': 'mastered',
        'masteredAt': FieldValue.serverTimestamp(),
      });

      // Archive associated flashcards
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        final flashcardsSnapshot = await FirebaseFirestore.instance
            .collection('flashcards')
            .where('userId', isEqualTo: authProvider.user!.id)
            .where('subjectId', isEqualTo: widget.subject.id)
            .get();

        final batch = FirebaseFirestore.instance.batch();
        for (final doc in flashcardsSnapshot.docs) {
          batch.update(doc.reference, {
            'status': 'archived',
            'archivedAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
      }

      if (mounted) {
        Navigator.pop(context); // Close loading
        Navigator.pop(context); // Go back to subjects list

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '✅ "${widget.subject.name}" archived! You can restore it anytime.'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error archiving subject: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Delete the subject permanently
  Future<void> _deleteSubject() async {
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Deleting subject...'),
            ],
          ),
        ),
      );

      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Delete associated flashcards first
      if (authProvider.user != null) {
        final flashcardsSnapshot = await FirebaseFirestore.instance
            .collection('flashcards')
            .where('userId', isEqualTo: authProvider.user!.id)
            .where('subjectId', isEqualTo: widget.subject.id)
            .get();

        final batch = FirebaseFirestore.instance.batch();
        for (final doc in flashcardsSnapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      // Delete subject
      await FirebaseFirestore.instance
          .collection('subjects')
          .doc(widget.subject.id)
          .delete();

      // Record in deletion history for analytics
      if (authProvider.user != null) {
        await FirebaseFirestore.instance
            .collection('deletion_history')
            .doc(authProvider.user!.id)
            .collection('deleted')
            .add({
          'contentId': widget.subject.id,
          'contentType': 'subject',
          'contentTitle': widget.subject.name,
          'deletedAt': FieldValue.serverTimestamp(),
          'reason': 'mastered_and_deleted',
          'masteryLevel': widget.subject.masteryLevel,
        });
      }

      if (mounted) {
        Navigator.pop(context); // Close loading
        Navigator.pop(context); // Go back to subjects list

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🗑️ "${widget.subject.name}" deleted permanently.'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting subject: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
