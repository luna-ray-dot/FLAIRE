import 'package:flutter/material.dart';
import '../../models/friend_suggestion.dart';
import '../../theme/app_theme.dart';

/// Colorful chip widget displaying a match reason
/// Shows icon, text, and confidence level
class MatchReasonChip extends StatelessWidget {
  final MatchReason reason;
  final bool showConfidence;

  const MatchReasonChip({
    super.key,
    required this.reason,
    this.showConfidence = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getReasonColor(reason.reason);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            reason.reason.icon,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(width: 6),
          Text(
            reason.reason.displayName,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (showConfidence) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${(reason.confidence * 100).toInt()}%',
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          if (reason.details != null) ...[
            const SizedBox(width: 4),
            Tooltip(
              message: reason.details!,
              child: Icon(
                Icons.info_outline,
                size: 14,
                color: color.withValues(alpha: 0.6),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getReasonColor(SuggestionReason reason) {
    switch (reason) {
      // Academic/Learning (Purple/Blue)
      case SuggestionReason.sharedSubjects:
      case SuggestionReason.similarSkillLevel:
      case SuggestionReason.sameLearningStyle:
      case SuggestionReason.complementarySkills:
        return Colors.blue;

      // Social (Pink/Purple)
      case SuggestionReason.mutualFriends:
      case SuggestionReason.sameGroups:
        return Colors.pink;

      // Goals/Interests (Green)
      case SuggestionReason.similarGoals:
      case SuggestionReason.highEngagement:
        return Colors.green;

      // Location/Context (Orange)
      case SuggestionReason.sameSchool:
      case SuggestionReason.sameLocation:
        return Colors.orange;

      // Time/Activity (Cyan)
      case SuggestionReason.similarSchedule:
      case SuggestionReason.activeAtSameTime:
        return Colors.cyan;
    }
  }
}

/// Expandable match reason card with full details
class MatchReasonCard extends StatelessWidget {
  final MatchReason reason;

  const MatchReasonCard({
    super.key,
    required this.reason,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getReasonColor(reason.reason);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                reason.reason.icon,
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reason.reason.displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    // Confidence badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: color.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified,
                            size: 14,
                            color: color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${(reason.confidence * 100).toInt()}%',
                            style: TextStyle(
                              color: color,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (reason.details != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    reason.details!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getReasonColor(SuggestionReason reason) {
    switch (reason) {
      case SuggestionReason.sharedSubjects:
      case SuggestionReason.similarSkillLevel:
      case SuggestionReason.sameLearningStyle:
      case SuggestionReason.complementarySkills:
        return Colors.blue;

      case SuggestionReason.mutualFriends:
      case SuggestionReason.sameGroups:
        return Colors.pink;

      case SuggestionReason.similarGoals:
      case SuggestionReason.highEngagement:
        return Colors.green;

      case SuggestionReason.sameSchool:
      case SuggestionReason.sameLocation:
        return Colors.orange;

      case SuggestionReason.similarSchedule:
      case SuggestionReason.activeAtSameTime:
        return Colors.cyan;
    }
  }
}
