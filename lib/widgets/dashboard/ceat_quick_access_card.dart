import 'package:flutter/material.dart';
import '../../navigation/app_router.dart';

/// CEAT Quick Access Card
///
/// Provides quick navigation to Cognitive-Emotional Adaptive Tutor features:
/// - Memory Graph Visualization
/// - Motivation Profile
/// - Emotion Tracking
class CEATQuickAccessCard extends StatelessWidget {
  const CEATQuickAccessCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.indigo.shade400,
              Colors.purple.shade600,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🧠 Adaptive Learning',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Personalized insights powered by CEAT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Quick Access Buttons
            Row(
              children: [
                Expanded(
                  child: _buildQuickButton(
                    context,
                    'Dashboard',
                    Icons.dashboard,
                    AppRouter.ceatDashboardRoute,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  // Emotion tracking runs as background service
                  child: _buildQuickButton(
                    context,
                    'Memory Graph',
                    Icons.psychology,
                    AppRouter.memoryGraphRoute,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildQuickButton(
                    context,
                    'Learning Paths',
                    Icons.route,
                    AppRouter.personalizedLearningPathsRoute,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickButton(
                    context,
                    'Analytics',
                    Icons.analytics,
                    AppRouter.analyticsRoute,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickButton(
    BuildContext context,
    String label,
    IconData icon,
    String route,
  ) {
    return ElevatedButton(
      onPressed: () {
        Navigator.pushNamed(context, route);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.2),
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
