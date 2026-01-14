import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/dashboard_2_service.dart';
import '../../navigation/app_router.dart';
import '../../utils/logger.dart';

/// A+ Daily Goals Widget
/// Shows progress towards daily study goals with circular progress
/// Includes streak status and streak freeze option
/// 🚀 OPTIMIZED: Uses provided data instead of loading independently
class DailyGoalsWidget extends StatefulWidget {
  final VoidCallback? onTap;
  final DailyGoalsData? initialData; // 🚀 OPTIMIZATION: Pre-loaded data

  const DailyGoalsWidget({
    super.key,
    this.onTap,
    this.initialData,
  });

  @override
  State<DailyGoalsWidget> createState() => _DailyGoalsWidgetState();
}

class _DailyGoalsWidgetState extends State<DailyGoalsWidget>
    with SingleTickerProviderStateMixin {
  final Dashboard2Service _dashboardService = Dashboard2Service();

  DailyGoalsData? _dailyGoals;
  StreakFreezeStatus? _streakStatus;
  bool _isLoading = true;
  late AnimationController _progressController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _progressAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeOutCubic),
    );

    // 🚀 OPTIMIZATION: Use initial data if provided
    if (widget.initialData != null) {
      _dailyGoals = widget.initialData;
      _isLoading = false;
      _progressController.forward();
    } else {
      _loadData();
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final goals = await _dashboardService.getDailyGoals(user.uid);
      final streak = await _dashboardService.getStreakFreezeStatus(user.uid);

      if (mounted) {
        setState(() {
          _dailyGoals = goals;
          _streakStatus = streak;
          _isLoading = false;
        });
        _progressController.forward();
      }
    } catch (e) {
      Logger.error('Failed to load daily goals: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingState();
    }

    final targetCards = _dailyGoals?.dailyCardGoal ?? 50;
    final completedCards = _dailyGoals?.cardsReviewedToday ?? 0;
    final progress = _dailyGoals?.cardProgress ?? 0.0;
    final currentStreak = _streakStatus?.currentStreak ?? 0;
    final hasStreakFreeze = (_streakStatus?.freezesOwned ?? 0) > 0;
    final streakAtRisk = _streakStatus?.streakAtRisk ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.orange.shade600.withValues(alpha: 0.9),
            Colors.deepOrange.shade400.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap ??
              () {
                AppRouter.pushNamed(context, AppRouter.studyRoute);
              },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Circular Progress
                AnimatedBuilder(
                  animation: _progressAnimation,
                  builder: (context, child) {
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 80,
                          height: 80,
                          child: CircularProgressIndicator(
                            value: progress * _progressAnimation.value,
                            strokeWidth: 8,
                            backgroundColor: Colors.white.withValues(alpha: 0.3),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress >= 1.0
                                  ? Colors.greenAccent
                                  : Colors.white,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$completedCards',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '/ $targetCards',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(width: 20),

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Daily Goal',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (progress >= 1.0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.greenAccent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                '✓ Complete!',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        progress >= 1.0
                            ? 'Great job! Goal achieved today 🎉'
                            : '${targetCards - completedCards} cards left to reach your goal',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Streak Row
                      Row(
                        children: [
                          // Streak Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_fire_department,
                                  color: currentStreak > 0
                                      ? Colors.yellow
                                      : Colors.white54,
                                  size: 18,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$currentStreak day streak',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Streak Freeze Badge
                          if (hasStreakFreeze)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.ac_unit,
                                      color: Colors.lightBlueAccent, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    'Freeze Ready',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          if (streakAtRisk && !hasStreakFreeze)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.warning,
                                      color: Colors.yellow, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    'At Risk!',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white54,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 130,
      decoration: BoxDecoration(
        color: Colors.grey.shade800.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
