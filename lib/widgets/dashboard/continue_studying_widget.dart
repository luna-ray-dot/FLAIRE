import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/dashboard_2_service.dart';
import '../../navigation/app_router.dart';
import '../../utils/logger.dart';

/// A+ Continue Studying Widget
/// One-tap resume from last study session
/// Shows due cards count and last subject studied
/// 🚀 OPTIMIZED: Uses provided data instead of loading independently
class ContinueStudyingWidget extends StatefulWidget {
  final ContinueStudyingData? initialData; // 🚀 OPTIMIZATION: Pre-loaded data

  const ContinueStudyingWidget({
    super.key,
    this.initialData,
  });

  @override
  State<ContinueStudyingWidget> createState() => _ContinueStudyingWidgetState();
}

class _ContinueStudyingWidgetState extends State<ContinueStudyingWidget> {
  final Dashboard2Service _dashboardService = Dashboard2Service();

  ContinueStudyingData? _continueData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    // 🚀 OPTIMIZATION: Use initial data if provided
    if (widget.initialData != null) {
      _continueData = widget.initialData;
      _isLoading = false;
    } else {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final data = await _dashboardService.getContinueStudyingData(user.uid);

      if (mounted) {
        setState(() {
          _continueData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Failed to load continue studying: $e');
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

    // Don't show if no data
    if (_continueData == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade700.withValues(alpha: 0.9),
            Colors.indigo.shade500.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // Navigate to subject
            if (_continueData!.subjectId != null) {
              AppRouter.pushNamed(
                context,
                AppRouter.studyRoute,
                arguments: {'subjectId': _continueData!.subjectId},
              );
            } else {
              AppRouter.pushNamed(context, AppRouter.studyRoute);
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Play Icon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),

                const SizedBox(width: 16),

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _continueData!.actionText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _continueData!.subjectName,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      // Stats Row
                      Row(
                        children: [
                          // Cards Remaining
                          _buildStatBadge(
                            icon: Icons.style_outlined,
                            value: '${_continueData!.cardsRemaining}',
                            label: 'cards',
                            color: Colors.orangeAccent,
                          ),
                          const SizedBox(width: 12),
                          // Progress
                          if (_continueData!.progress > 0)
                            _buildStatBadge(
                              icon: Icons.pie_chart_outline,
                              value:
                                  '${(_continueData!.progress * 100).toInt()}%',
                              label: 'done',
                              color: Colors.greenAccent,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatBadge({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            '$value $label',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 100,
      decoration: BoxDecoration(
        color: Colors.grey.shade800.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
