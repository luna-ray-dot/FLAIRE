import 'package:flutter/material.dart';
import '../../models/ceat/motivation_profile.dart';

/// Widget to display motivation insights and engagement
class MotivationInsightsCard extends StatelessWidget {
  final MotivationProfile motivationProfile;

  const MotivationInsightsCard({
    super.key,
    required this.motivationProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Motivation Profile',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Motivation Type Badge
            Row(
              children: [
                Icon(
                  _getMotivationIcon(motivationProfile.primaryMotivation),
                  color: Colors.purple,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getMotivationLabel(
                            motivationProfile.primaryMotivation),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _getMotivationDescription(
                            motivationProfile.primaryMotivation),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Preference Scores
            _buildPreferencesList(),

            const SizedBox(height: 16),

            // Encouragement Phrases
            if (motivationProfile.encouragementStyle.phrases.isNotEmpty) ...[
              const Text(
                'Personalized Encouragement',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              ...motivationProfile.encouragementStyle.phrases
                  .take(3)
                  .map((phrase) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          phrase,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            const SizedBox(height: 16),

            // Session Stats
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn(
                    icon: Icons.schedule,
                    label: 'Sessions',
                    value: '${motivationProfile.totalSessions}',
                  ),
                  Container(
                    width: 1,
                    height: 30,
                    color: Colors.purple.shade200,
                  ),
                  _buildStatColumn(
                    icon: Icons.star,
                    label: 'Battles',
                    value: '${motivationProfile.totalBattles}',
                  ),
                  Container(
                    width: 1,
                    height: 30,
                    color: Colors.purple.shade200,
                  ),
                  _buildStatColumn(
                    icon: Icons.emoji_events,
                    label: 'Achievements',
                    value: '${motivationProfile.totalAchievements}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreferencesList() {
    final topPreferences = motivationProfile.preferences.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Motivation Preferences',
          style: TextStyle(
              fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...topPreferences.take(3).map((entry) {
          final percent = (entry.value * 100).toInt();
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key.substring(0, 1).toUpperCase() +
                          entry.key.substring(1),
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: entry.value,
                    backgroundColor: Colors.grey.shade200,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.purple),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStatColumn({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.purple, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.purple,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  IconData _getMotivationIcon(MotivationType type) {
    switch (type) {
      case MotivationType.achiever:
        return Icons.emoji_events;
      case MotivationType.competitor:
        return Icons.sports_esports;
      case MotivationType.mastery:
        return Icons.psychology;
      case MotivationType.social:
        return Icons.people;
      case MotivationType.progressDriven:
        return Icons.trending_up;
      case MotivationType.balanced:
        return Icons.balance;
    }
  }

  String _getMotivationLabel(MotivationType type) {
    switch (type) {
      case MotivationType.achiever:
        return 'Achiever';
      case MotivationType.competitor:
        return 'Competitor';
      case MotivationType.mastery:
        return 'Mastery Focused';
      case MotivationType.social:
        return 'Social Learner';
      case MotivationType.progressDriven:
        return 'Progress Driven';
      case MotivationType.balanced:
        return 'Balanced';
    }
  }

  String _getMotivationDescription(MotivationType type) {
    switch (type) {
      case MotivationType.achiever:
        return 'Driven by badges and achievements';
      case MotivationType.competitor:
        return 'Motivated by rankings and competition';
      case MotivationType.mastery:
        return 'Focused on deep understanding';
      case MotivationType.social:
        return 'Learns best through collaboration';
      case MotivationType.progressDriven:
        return 'Motivated by visible progress';
      case MotivationType.balanced:
        return 'Mix of motivations';
    }
  }
}
