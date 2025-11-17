/// **Gamification Dashboard Widget**
///
/// Displays user's progression stats using FlashcardProgressionService.
/// Shows XP, level, streaks, daily goals, and recent achievements.
///
/// Features:
/// - XP bar with level progress
/// - Streak counter with fire icon
/// - Daily goal progress (circular indicator)
/// - Recent achievements (max 3)
/// - Real-time data from Firebase
library;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flaire/services/flashcard_progression_service.dart';
import 'package:flaire/models/user_progression.dart';
import 'package:flaire/theme/app_theme.dart';
import 'package:flaire/utils/logger.dart';

class GamificationDashboard extends StatefulWidget {
  final bool isCompact;

  const GamificationDashboard({
    super.key,
    this.isCompact = false,
  });

  @override
  State<GamificationDashboard> createState() => _GamificationDashboardState();
}

class _GamificationDashboardState extends State<GamificationDashboard> {
  late FlashcardProgressionService _progressionService;
  UserProgression? _progression;
  Map<String, dynamic>? _dailyGoal;
  Map<String, dynamic>? _streak;
  List<Map<String, dynamic>> _recentAchievements = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _progressionService = FlashcardProgressionService();
    _loadProgressionData();
  }

  Future<void> _loadProgressionData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
        _error = 'Please sign in to view your progress';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load all progression data
      final progression =
          await _progressionService.getUserProgression(user.uid);
      final dailyGoal = await _progressionService.getDailyGoal(user.uid);
      final streak = await _progressionService.getCurrentStreak(user.uid);
      final achievements =
          await _progressionService.getRecentAchievements(user.uid, limit: 3);

      if (mounted) {
        setState(() {
          _progression = progression;
          _dailyGoal = dailyGoal;
          _streak = streak;
          _recentAchievements = achievements;
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      Logger.error('Failed to load progression data', user.uid, e, stackTrace);
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load progress data';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_error != null) {
      return _buildErrorState();
    }

    if (widget.isCompact) {
      return _buildCompactView();
    }

    return _buildFullView();
  }

  Widget _buildLoadingState() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        height: widget.isCompact ? 120 : 300,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadProgressionData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullView() {
    final currentLevel = _progression?.currentLevel ?? 1;
    final currentXp = _progression?.totalXp ?? 0;
    final xpForNextLevel = _progressionService.getXpForLevel(currentLevel + 1);
    final xpForCurrentLevel = _progressionService.getXpForLevel(currentLevel);
    final xpProgress = currentXp - xpForCurrentLevel;
    final xpRequired = xpForNextLevel - xpForCurrentLevel;
    final progressPercent = xpProgress / xpRequired;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryColor.withValues(alpha: 0.1),
              Colors.white,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Progress',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    Text(
                      'Keep up the great work!',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadProgressionData,
                  tooltip: 'Refresh',
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Level and XP
            Row(
              children: [
                // Level Badge
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primaryColor, AppTheme.accentColor],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '$currentLevel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // XP Progress
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Level $currentLevel',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '$xpProgress / $xpRequired XP',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progressPercent.clamp(0.0, 1.0),
                          minHeight: 12,
                          backgroundColor: Colors.grey[200],
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(progressPercent * 100).toInt()}% to Level ${currentLevel + 1}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Stats Row
            Row(
              children: [
                Expanded(
                    child: _buildStatCard(
                  icon: Icons.local_fire_department,
                  iconColor: Colors.orange,
                  label: 'Streak',
                  value: '${_streak?['currentStreak'] ?? 0}',
                  subtitle: 'days',
                )),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildStatCard(
                  icon: Icons.emoji_events,
                  iconColor: Colors.amber,
                  label: 'Achievements',
                  value: '${_progression?.achievementsUnlocked.length ?? 0}',
                  subtitle: 'unlocked',
                )),
              ],
            ),
            const SizedBox(height: 16),

            // Daily Goal
            if (_dailyGoal != null) ...[
              const Divider(),
              const SizedBox(height: 16),
              _buildDailyGoalSection(),
              const SizedBox(height: 16),
            ],

            // Recent Achievements
            if (_recentAchievements.isNotEmpty) ...[
              const Divider(),
              const SizedBox(height: 16),
              Text(
                'Recent Achievements',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              ..._recentAchievements
                  .map((achievement) => _buildAchievementTile(achievement)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCompactView() {
    final currentLevel = _progression?.currentLevel ?? 1;
    final currentXp = _progression?.totalXp ?? 0;
    final xpForNextLevel = _progressionService.getXpForLevel(currentLevel + 1);
    final xpForCurrentLevel = _progressionService.getXpForLevel(currentLevel);
    final xpProgress = currentXp - xpForCurrentLevel;
    final xpRequired = xpForNextLevel - xpForCurrentLevel;
    final progressPercent = xpProgress / xpRequired;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Level Badge
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.accentColor],
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$currentLevel',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Progress
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'Level $currentLevel',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.local_fire_department,
                        color: Colors.orange,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${_streak?['currentStreak'] ?? 0}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progressPercent.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: Colors.grey[200],
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$xpProgress / $xpRequired XP',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 10,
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

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: iconColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyGoalSection() {
    final targetCards = _dailyGoal?['targetCards'] ?? 20;
    final completedCards = _dailyGoal?['completedCards'] ?? 0;
    final progress = completedCards / targetCards;

    return Row(
      children: [
        // Circular Progress
        SizedBox(
          width: 60,
          height: 60,
          child: Stack(
            children: [
              CircularProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                strokeWidth: 6,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress >= 1.0 ? Colors.green : AppTheme.primaryColor,
                ),
              ),
              Center(
                child: Icon(
                  progress >= 1.0 ? Icons.check : Icons.flag,
                  color: progress >= 1.0 ? Colors.green : AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),

        // Goal Info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily Goal',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '$completedCards / $targetCards cards',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                progress >= 1.0
                    ? '🎉 Goal achieved!'
                    : '${(progress * 100).toInt()}% complete',
                style: TextStyle(
                  color: progress >= 1.0 ? Colors.green : AppTheme.primaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAchievementTile(Map<String, dynamic> achievement) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events, color: Colors.amber[700], size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement['name'] ?? 'Achievement',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  achievement['description'] ?? '',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            '+${achievement['xpReward'] ?? 0} XP',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.amber[700],
            ),
          ),
        ],
      ),
    );
  }
}
